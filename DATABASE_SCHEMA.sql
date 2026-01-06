-- ============================================================================
-- APPLICATION MUSCULATION HIGH-PERFORMANCE
-- Schéma de Base de Données SQLite (Offline-First)
-- ============================================================================
-- Version: 1.0
-- Compatible: SQLite 3.35+
-- Features: JSON support, Generated columns, Strict typing
-- ============================================================================

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;  -- Write-Ahead Logging pour performance
PRAGMA synchronous = NORMAL;

-- ============================================================================
-- TABLES PRINCIPALES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TABLE: users
-- Description: Profil utilisateur et préférences
-- ----------------------------------------------------------------------------
CREATE TABLE users (
    id                  TEXT PRIMARY KEY,           -- UUID
    email               TEXT UNIQUE,
    display_name        TEXT,

    -- Préférences
    weight_unit         TEXT DEFAULT 'kg' CHECK (weight_unit IN ('kg', 'lb')),
    weight_display_mode TEXT DEFAULT 'per_hand' CHECK (weight_display_mode IN ('per_hand', 'total')),
    default_rest_time   INTEGER DEFAULT 90,         -- Secondes
    auto_progressive    REAL DEFAULT 0.025,         -- +2.5% par défaut

    -- Timestamps
    created_at          INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at          INTEGER NOT NULL DEFAULT (unixepoch()),
    synced_at           INTEGER,                    -- NULL = jamais sync

    -- Soft delete
    deleted_at          INTEGER
);

-- ----------------------------------------------------------------------------
-- TABLE: equipment
-- Description: Types d'équipements disponibles
-- ----------------------------------------------------------------------------
CREATE TABLE equipment (
    id              TEXT PRIMARY KEY,
    name            TEXT NOT NULL,                  -- 'Barbell', 'Dumbbell', 'Cable', etc.
    icon            TEXT,                           -- Nom icône pour UI
    default_weight  REAL DEFAULT 0,                 -- Poids de la barre (20kg barbell)
    created_at      INTEGER NOT NULL DEFAULT (unixepoch())
);

-- Données de référence
INSERT INTO equipment (id, name, icon, default_weight) VALUES
    ('barbell', 'Barre Olympique', 'barbell', 20),
    ('ez_bar', 'Barre EZ', 'ez_bar', 10),
    ('dumbbell', 'Haltères', 'dumbbell', 0),
    ('cable', 'Poulie/Cable', 'cable', 0),
    ('machine', 'Machine', 'machine', 0),
    ('bodyweight', 'Poids du Corps', 'body', 0),
    ('kettlebell', 'Kettlebell', 'kettlebell', 0),
    ('smith', 'Smith Machine', 'smith', 20),
    ('resistance_band', 'Élastique', 'band', 0);

-- ----------------------------------------------------------------------------
-- TABLE: muscle_groups
-- Description: Groupes musculaires pour le heatmap
-- ----------------------------------------------------------------------------
CREATE TABLE muscle_groups (
    id              TEXT PRIMARY KEY,
    name            TEXT NOT NULL,
    display_name    TEXT NOT NULL,
    body_region     TEXT CHECK (body_region IN ('upper', 'lower', 'core')),
    svg_path_id     TEXT                            -- ID du path SVG pour heatmap
);

INSERT INTO muscle_groups (id, name, display_name, body_region, svg_path_id) VALUES
    ('chest', 'Chest', 'Pectoraux', 'upper', 'path_chest'),
    ('back_lats', 'Lats', 'Dorsaux', 'upper', 'path_lats'),
    ('back_upper', 'Upper Back', 'Haut du dos', 'upper', 'path_upper_back'),
    ('shoulders_front', 'Front Delts', 'Deltoïdes Ant.', 'upper', 'path_front_delt'),
    ('shoulders_side', 'Side Delts', 'Deltoïdes Lat.', 'upper', 'path_side_delt'),
    ('shoulders_rear', 'Rear Delts', 'Deltoïdes Post.', 'upper', 'path_rear_delt'),
    ('biceps', 'Biceps', 'Biceps', 'upper', 'path_biceps'),
    ('triceps', 'Triceps', 'Triceps', 'upper', 'path_triceps'),
    ('forearms', 'Forearms', 'Avant-bras', 'upper', 'path_forearms'),
    ('quads', 'Quadriceps', 'Quadriceps', 'lower', 'path_quads'),
    ('hamstrings', 'Hamstrings', 'Ischio-jambiers', 'lower', 'path_hamstrings'),
    ('glutes', 'Glutes', 'Fessiers', 'lower', 'path_glutes'),
    ('calves', 'Calves', 'Mollets', 'lower', 'path_calves'),
    ('abs', 'Abs', 'Abdominaux', 'core', 'path_abs'),
    ('obliques', 'Obliques', 'Obliques', 'core', 'path_obliques'),
    ('lower_back', 'Lower Back', 'Lombaires', 'core', 'path_lower_back'),
    ('traps', 'Traps', 'Trapèzes', 'upper', 'path_traps');

-- ----------------------------------------------------------------------------
-- TABLE: exercises
-- Description: Catalogue d'exercices avec profil musculaire
-- ----------------------------------------------------------------------------
CREATE TABLE exercises (
    id              TEXT PRIMARY KEY,               -- UUID ou slug unique
    name            TEXT NOT NULL,
    name_en         TEXT,                           -- Pour recherche multilingue

    -- Classification
    equipment_id    TEXT REFERENCES equipment(id),
    category        TEXT CHECK (category IN ('compound', 'isolation', 'cardio', 'mobility')),
    movement_type   TEXT CHECK (movement_type IN ('push', 'pull', 'legs', 'core', 'other')),

    -- Profil musculaire (JSON avec pondérations)
    -- Format: {"muscle_id": weight, ...} où weight entre 0.0 et 1.0
    -- Exemple: {"quads": 1.0, "glutes": 0.5, "hamstrings": 0.3}
    muscle_profile  TEXT NOT NULL DEFAULT '{}',     -- JSON

    -- Caractéristiques
    is_unilateral   INTEGER DEFAULT 0,              -- 0=false, 1=true
    is_bodyweight   INTEGER DEFAULT 0,
    is_custom       INTEGER DEFAULT 0,              -- Créé par l'utilisateur

    -- Paramètres par défaut
    default_rest    INTEGER DEFAULT 90,             -- Secondes

    -- Instructions (optionnel)
    instructions    TEXT,                           -- Markdown
    video_url       TEXT,

    -- Metadata
    created_by      TEXT REFERENCES users(id),      -- NULL = système
    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    deleted_at      INTEGER
);

-- Index pour recherche rapide
CREATE INDEX idx_exercises_name ON exercises(name);
CREATE INDEX idx_exercises_equipment ON exercises(equipment_id);
CREATE INDEX idx_exercises_category ON exercises(category);

-- ----------------------------------------------------------------------------
-- TABLE: user_exercise_settings
-- Description: Paramètres personnalisés par exercice et utilisateur
-- ----------------------------------------------------------------------------
CREATE TABLE user_exercise_settings (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES users(id),
    exercise_id     TEXT NOT NULL REFERENCES exercises(id),

    -- Overrides
    custom_rest     INTEGER,                        -- Override rest par défaut
    notes           TEXT,                           -- Notes personnelles

    -- Dernières valeurs (pour pré-remplissage rapide)
    last_weight     REAL,
    last_reps       INTEGER,
    last_rpe        REAL,

    -- 1RM calculé (cache)
    estimated_1rm   REAL,
    estimated_1rm_date INTEGER,

    -- Statistiques
    times_performed INTEGER DEFAULT 0,

    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at      INTEGER NOT NULL DEFAULT (unixepoch()),

    UNIQUE(user_id, exercise_id)
);

CREATE INDEX idx_user_exercise_user ON user_exercise_settings(user_id);

-- ----------------------------------------------------------------------------
-- TABLE: workout_templates
-- Description: Modèles de séances réutilisables
-- ----------------------------------------------------------------------------
CREATE TABLE workout_templates (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES users(id),
    name            TEXT NOT NULL,
    description     TEXT,

    -- Structure des exercices (JSON)
    -- Format: [{"exercise_id": "...", "target_sets": 4, "target_reps": "8-12", "rest": 90}, ...]
    exercises       TEXT NOT NULL DEFAULT '[]',     -- JSON Array

    -- Métadonnées
    estimated_duration INTEGER,                     -- Minutes
    difficulty      TEXT CHECK (difficulty IN ('beginner', 'intermediate', 'advanced')),

    -- Statistiques d'usage
    times_used      INTEGER DEFAULT 0,
    last_used_at    INTEGER,

    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    deleted_at      INTEGER
);

CREATE INDEX idx_templates_user ON workout_templates(user_id);

-- ----------------------------------------------------------------------------
-- TABLE: workouts
-- Description: Séances d'entraînement (instances)
-- ----------------------------------------------------------------------------
CREATE TABLE workouts (
    id              TEXT PRIMARY KEY,               -- UUID
    user_id         TEXT NOT NULL REFERENCES users(id),
    template_id     TEXT REFERENCES workout_templates(id),

    -- Informations basiques
    name            TEXT,                           -- Nom optionnel
    date            TEXT NOT NULL,                  -- ISO 8601: 'YYYY-MM-DD'
    started_at      INTEGER NOT NULL,               -- Timestamp début
    finished_at     INTEGER,                        -- NULL = en cours

    -- État de la session
    status          TEXT DEFAULT 'active' CHECK (status IN ('active', 'paused', 'finished', 'abandoned')),

    -- Données contextuelles
    bodyweight      REAL,                           -- Poids du jour (pour exercices poids de corps)
    notes           TEXT,
    mood            INTEGER CHECK (mood BETWEEN 1 AND 5),
    energy_level    INTEGER CHECK (energy_level BETWEEN 1 AND 5),

    -- Statistiques calculées (dénormalisées pour performance)
    total_volume    REAL GENERATED ALWAYS AS (0) VIRTUAL,  -- Recalculé via trigger
    total_sets      INTEGER DEFAULT 0,
    duration_mins   INTEGER GENERATED ALWAYS AS (
        CASE WHEN finished_at IS NOT NULL
        THEN (finished_at - started_at) / 60
        ELSE NULL END
    ) VIRTUAL,

    -- Sync
    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    synced_at       INTEGER,
    deleted_at      INTEGER
);

CREATE INDEX idx_workouts_user ON workouts(user_id);
CREATE INDEX idx_workouts_date ON workouts(date);
CREATE INDEX idx_workouts_status ON workouts(status);
CREATE INDEX idx_workouts_user_date ON workouts(user_id, date DESC);

-- ----------------------------------------------------------------------------
-- TABLE: workout_exercises
-- Description: Exercices planifiés dans une séance (ordre et paramètres)
-- ----------------------------------------------------------------------------
CREATE TABLE workout_exercises (
    id              TEXT PRIMARY KEY,
    workout_id      TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
    exercise_id     TEXT NOT NULL REFERENCES exercises(id),

    -- Position dans la séance
    sort_order      INTEGER NOT NULL DEFAULT 0,

    -- Objectifs pour cet exercice dans cette séance
    target_sets     INTEGER,
    target_reps     TEXT,                           -- "8-12" ou "8"
    target_weight   REAL,

    -- Paramètres spécifiques
    rest_seconds    INTEGER,                        -- Override pour cette séance

    -- Notes spécifiques à cette instance
    notes           TEXT,

    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),

    UNIQUE(workout_id, sort_order)
);

CREATE INDEX idx_workout_exercises_workout ON workout_exercises(workout_id);

-- ----------------------------------------------------------------------------
-- TABLE: sets
-- Description: Séries individuelles - COEUR DE L'APPLICATION
-- ----------------------------------------------------------------------------
CREATE TABLE sets (
    id              TEXT PRIMARY KEY,               -- UUID
    workout_id      TEXT NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
    workout_exercise_id TEXT REFERENCES workout_exercises(id),
    exercise_id     TEXT NOT NULL REFERENCES exercises(id),
    user_id         TEXT NOT NULL REFERENCES users(id),

    -- Position
    set_number      INTEGER NOT NULL,               -- 1, 2, 3... dans l'exercice

    -- Données de performance
    weight          REAL NOT NULL DEFAULT 0,        -- Poids UNITAIRE (par main si unilatéral)
    reps            INTEGER NOT NULL DEFAULT 0,
    rpe             REAL CHECK (rpe BETWEEN 1 AND 10),  -- Rate of Perceived Exertion
    rir             INTEGER CHECK (rir BETWEEN 0 AND 10), -- Reps In Reserve (calculé: 10 - rpe)

    -- Tags (Bitmask)
    -- 1=WARMUP, 2=FAILURE, 4=DROP_SET, 8=MYO_REPS, 16=PR, 32=ASSISTED, 64=PAUSED
    tags            INTEGER DEFAULT 0,

    -- Temps de repos APRÈS cette série
    rest_time       INTEGER,                        -- Secondes (mesuré réellement)
    planned_rest    INTEGER,                        -- Secondes (prévu)

    -- Données avancées (optionnel)
    velocity        REAL,                           -- m/s (si VBT disponible)
    rom             REAL,                           -- Range of Motion % (si mesuré)
    tempo           TEXT,                           -- "3-1-2-0" format

    -- Calculs (colonnes générées)
    volume REAL GENERATED ALWAYS AS (
        CASE
            WHEN tags & 1 = 1 THEN 0                -- Warmup exclu
            ELSE weight * reps
        END
    ) STORED,

    -- Timestamps
    performed_at    INTEGER NOT NULL DEFAULT (unixepoch()),
    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    updated_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    synced_at       INTEGER,

    -- Pour résolution de conflits
    device_id       TEXT,                           -- ID appareil d'origine

    deleted_at      INTEGER
);

-- Index critiques pour performance
CREATE INDEX idx_sets_workout ON sets(workout_id);
CREATE INDEX idx_sets_exercise ON sets(exercise_id);
CREATE INDEX idx_sets_user_exercise ON sets(user_id, exercise_id);
CREATE INDEX idx_sets_user_date ON sets(user_id, performed_at DESC);
CREATE INDEX idx_sets_workout_exercise ON sets(workout_id, exercise_id, set_number);

-- ----------------------------------------------------------------------------
-- TABLE: personal_records
-- Description: Records personnels (PR) - Cache pour accès rapide
-- ----------------------------------------------------------------------------
CREATE TABLE personal_records (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES users(id),
    exercise_id     TEXT NOT NULL REFERENCES exercises(id),

    -- Type de record
    record_type     TEXT NOT NULL CHECK (record_type IN (
        'weight_1rm',           -- 1RM estimé max
        'weight_actual',        -- Poids max soulevé (any reps)
        'volume_session',       -- Volume max en une séance
        'volume_set',           -- Volume max en une série
        'reps_at_weight'        -- Max reps à un poids donné
    )),

    -- Valeur du record
    value           REAL NOT NULL,
    secondary_value REAL,                           -- Ex: reps pour reps_at_weight

    -- Référence à la série qui a établi le record
    set_id          TEXT REFERENCES sets(id),
    workout_id      TEXT REFERENCES workouts(id),
    achieved_at     INTEGER NOT NULL,

    -- Historique (pour voir la progression)
    previous_value  REAL,
    improvement_pct REAL,

    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),

    UNIQUE(user_id, exercise_id, record_type)
);

CREATE INDEX idx_pr_user ON personal_records(user_id);
CREATE INDEX idx_pr_exercise ON personal_records(exercise_id);

-- ============================================================================
-- TABLES DE SUPPORT
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TABLE: session_state
-- Description: État persistant de la session active (crash recovery)
-- ----------------------------------------------------------------------------
CREATE TABLE session_state (
    id                  TEXT PRIMARY KEY DEFAULT 'current',
    user_id             TEXT REFERENCES users(id),
    workout_id          TEXT REFERENCES workouts(id),

    -- Position courante
    current_exercise_idx INTEGER DEFAULT 0,
    current_set_idx      INTEGER DEFAULT 0,
    scroll_position      REAL,

    -- Timer de repos
    rest_timer_end      INTEGER,                    -- Timestamp de fin (NULL = pas de timer)
    rest_timer_duration INTEGER,                    -- Durée initiale

    -- UI State
    expanded_exercise_id TEXT,
    input_weight        REAL,                       -- Valeur en cours de saisie
    input_reps          INTEGER,

    last_updated        INTEGER NOT NULL DEFAULT (unixepoch())
);

-- Garantir une seule session active par user
CREATE UNIQUE INDEX idx_session_state_user ON session_state(user_id);

-- ----------------------------------------------------------------------------
-- TABLE: sync_queue
-- Description: File d'attente pour synchronisation offline
-- ----------------------------------------------------------------------------
CREATE TABLE sync_queue (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,

    -- Entité concernée
    entity_type     TEXT NOT NULL,                  -- 'set', 'workout', 'user', etc.
    entity_id       TEXT NOT NULL,                  -- UUID de l'entité

    -- Opération
    operation       TEXT NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),

    -- Données
    payload         TEXT NOT NULL,                  -- JSON complet de l'entité

    -- Gestion de la queue
    status          TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'failed')),
    attempts        INTEGER DEFAULT 0,
    max_attempts    INTEGER DEFAULT 5,
    last_attempt_at INTEGER,
    last_error      TEXT,

    -- Timestamps
    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),
    processed_at    INTEGER
);

CREATE INDEX idx_sync_queue_status ON sync_queue(status);
CREATE INDEX idx_sync_queue_created ON sync_queue(created_at);

-- ----------------------------------------------------------------------------
-- TABLE: user_plates
-- Description: Configuration des plaques disponibles pour l'utilisateur
-- ----------------------------------------------------------------------------
CREATE TABLE user_plates (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES users(id),

    -- Configuration
    weight          REAL NOT NULL,                  -- Poids de la plaque
    quantity        INTEGER DEFAULT 2,              -- Nombre de plaques dispo (paire = 2)
    color           TEXT,                           -- Couleur pour visualisation
    is_default      INTEGER DEFAULT 1,              -- Inclure dans calcul par défaut

    created_at      INTEGER NOT NULL DEFAULT (unixepoch()),

    UNIQUE(user_id, weight)
);

-- Plaques standard par défaut
INSERT INTO user_plates (id, user_id, weight, quantity, color) VALUES
    ('default_25', 'system', 25, 2, '#FF0000'),
    ('default_20', 'system', 20, 4, '#0000FF'),
    ('default_15', 'system', 15, 2, '#FFFF00'),
    ('default_10', 'system', 10, 4, '#00FF00'),
    ('default_5', 'system', 5, 4, '#FFFFFF'),
    ('default_2.5', 'system', 2.5, 4, '#000000'),
    ('default_1.25', 'system', 1.25, 4, '#808080');

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Trigger: Mise à jour automatique de updated_at
CREATE TRIGGER trg_sets_updated_at
AFTER UPDATE ON sets
BEGIN
    UPDATE sets SET updated_at = unixepoch() WHERE id = NEW.id;
END;

CREATE TRIGGER trg_workouts_updated_at
AFTER UPDATE ON workouts
BEGIN
    UPDATE workouts SET updated_at = unixepoch() WHERE id = NEW.id;
END;

-- Trigger: Mise à jour du total_sets dans workout
CREATE TRIGGER trg_update_workout_sets_insert
AFTER INSERT ON sets
WHEN NEW.deleted_at IS NULL AND (NEW.tags & 1) = 0  -- Pas warmup, pas supprimé
BEGIN
    UPDATE workouts
    SET total_sets = (
        SELECT COUNT(*) FROM sets
        WHERE workout_id = NEW.workout_id
        AND deleted_at IS NULL
        AND (tags & 1) = 0
    )
    WHERE id = NEW.workout_id;
END;

CREATE TRIGGER trg_update_workout_sets_delete
AFTER UPDATE OF deleted_at ON sets
BEGIN
    UPDATE workouts
    SET total_sets = (
        SELECT COUNT(*) FROM sets
        WHERE workout_id = NEW.workout_id
        AND deleted_at IS NULL
        AND (tags & 1) = 0
    )
    WHERE id = NEW.workout_id;
END;

-- Trigger: Ajouter à sync_queue automatiquement
CREATE TRIGGER trg_sync_queue_sets_insert
AFTER INSERT ON sets
BEGIN
    INSERT INTO sync_queue (entity_type, entity_id, operation, payload)
    VALUES ('set', NEW.id, 'INSERT', json_object(
        'id', NEW.id,
        'workout_id', NEW.workout_id,
        'exercise_id', NEW.exercise_id,
        'user_id', NEW.user_id,
        'set_number', NEW.set_number,
        'weight', NEW.weight,
        'reps', NEW.reps,
        'rpe', NEW.rpe,
        'tags', NEW.tags,
        'rest_time', NEW.rest_time,
        'performed_at', NEW.performed_at,
        'device_id', NEW.device_id
    ));
END;

CREATE TRIGGER trg_sync_queue_sets_update
AFTER UPDATE ON sets
WHEN OLD.synced_at IS NOT NULL  -- Seulement si déjà synchronisé
BEGIN
    INSERT INTO sync_queue (entity_type, entity_id, operation, payload)
    VALUES ('set', NEW.id, 'UPDATE', json_object(
        'id', NEW.id,
        'weight', NEW.weight,
        'reps', NEW.reps,
        'rpe', NEW.rpe,
        'tags', NEW.tags,
        'updated_at', NEW.updated_at
    ));
END;

-- Trigger: Mise à jour last_weight/last_reps dans user_exercise_settings
CREATE TRIGGER trg_update_user_exercise_stats
AFTER INSERT ON sets
WHEN (NEW.tags & 1) = 0  -- Pas un warmup
BEGIN
    INSERT INTO user_exercise_settings (id, user_id, exercise_id, last_weight, last_reps, last_rpe, times_performed)
    VALUES (
        NEW.user_id || '_' || NEW.exercise_id,
        NEW.user_id,
        NEW.exercise_id,
        NEW.weight,
        NEW.reps,
        NEW.rpe,
        1
    )
    ON CONFLICT(user_id, exercise_id) DO UPDATE SET
        last_weight = NEW.weight,
        last_reps = NEW.reps,
        last_rpe = NEW.rpe,
        times_performed = times_performed + 1,
        updated_at = unixepoch();
END;

-- ============================================================================
-- VUES UTILITAIRES
-- ============================================================================

-- Vue: Résumé des séances récentes
CREATE VIEW v_recent_workouts AS
SELECT
    w.id,
    w.user_id,
    w.name,
    w.date,
    w.status,
    w.duration_mins,
    w.total_sets,
    COUNT(DISTINCT s.exercise_id) as exercise_count,
    SUM(s.volume) as total_volume,
    w.created_at
FROM workouts w
LEFT JOIN sets s ON s.workout_id = w.id AND s.deleted_at IS NULL
WHERE w.deleted_at IS NULL
GROUP BY w.id
ORDER BY w.date DESC, w.started_at DESC;

-- Vue: Dernière performance par exercice (pour pré-remplissage)
CREATE VIEW v_last_performance AS
SELECT
    s.user_id,
    s.exercise_id,
    e.name as exercise_name,
    s.weight as last_weight,
    s.reps as last_reps,
    s.rpe as last_rpe,
    s.performed_at,
    ROW_NUMBER() OVER (PARTITION BY s.user_id, s.exercise_id ORDER BY s.performed_at DESC) as rn
FROM sets s
JOIN exercises e ON e.id = s.exercise_id
WHERE s.deleted_at IS NULL
AND (s.tags & 1) = 0  -- Exclure warmup
;

-- Vue: Statistiques par exercice
CREATE VIEW v_exercise_stats AS
SELECT
    s.user_id,
    s.exercise_id,
    e.name as exercise_name,
    COUNT(*) as total_sets,
    SUM(s.reps) as total_reps,
    SUM(s.volume) as total_volume,
    MAX(s.weight) as max_weight,
    AVG(s.weight) as avg_weight,
    MAX(s.performed_at) as last_performed
FROM sets s
JOIN exercises e ON e.id = s.exercise_id
WHERE s.deleted_at IS NULL
AND (s.tags & 1) = 0
GROUP BY s.user_id, s.exercise_id;

-- Vue: Volume par groupe musculaire (pour heatmap)
CREATE VIEW v_muscle_volume AS
SELECT
    s.user_id,
    mg.id as muscle_id,
    mg.display_name as muscle_name,
    mg.body_region,
    SUM(
        s.volume * CAST(json_extract(e.muscle_profile, '$.' || mg.id) AS REAL)
    ) as weighted_volume,
    strftime('%Y-%W', datetime(s.performed_at, 'unixepoch')) as week
FROM sets s
JOIN exercises e ON e.id = s.exercise_id
CROSS JOIN muscle_groups mg
WHERE s.deleted_at IS NULL
AND (s.tags & 1) = 0
AND json_extract(e.muscle_profile, '$.' || mg.id) IS NOT NULL
GROUP BY s.user_id, mg.id, week;

-- ============================================================================
-- FONCTIONS & REQUÊTES COURANTES (Commentées pour référence)
-- ============================================================================

/*
-- Requête: Pré-remplissage intelligent
SELECT weight, reps, rpe
FROM sets
WHERE exercise_id = :exercise_id
AND user_id = :user_id
AND (tags & 1) = 0  -- Pas warmup
AND deleted_at IS NULL
ORDER BY performed_at DESC
LIMIT 1;

-- Requête: Calcul volume séance
SELECT SUM(
    CASE
        WHEN (tags & 1) = 1 THEN 0  -- Warmup exclu
        ELSE weight * reps *
            CASE WHEN e.is_unilateral = 1 THEN 2 ELSE 1 END
    END
) as total_volume
FROM sets s
JOIN exercises e ON e.id = s.exercise_id
WHERE s.workout_id = :workout_id
AND s.deleted_at IS NULL;

-- Requête: Détection PR
SELECT
    CASE WHEN s.weight > COALESCE(pr.value, 0) THEN 1 ELSE 0 END as is_pr
FROM sets s
LEFT JOIN personal_records pr ON pr.user_id = s.user_id
    AND pr.exercise_id = s.exercise_id
    AND pr.record_type = 'weight_actual'
WHERE s.id = :set_id;

-- Requête: Historique exercice pour graphe
SELECT
    DATE(datetime(performed_at, 'unixepoch')) as date,
    MAX(weight) as max_weight,
    SUM(volume) as session_volume,
    COUNT(*) as set_count
FROM sets
WHERE exercise_id = :exercise_id
AND user_id = :user_id
AND (tags & 1) = 0
AND deleted_at IS NULL
GROUP BY DATE(datetime(performed_at, 'unixepoch'))
ORDER BY date DESC
LIMIT 30;
*/

-- ============================================================================
-- DONNÉES INITIALES - EXERCICES DE BASE
-- ============================================================================

INSERT INTO exercises (id, name, name_en, equipment_id, category, movement_type, muscle_profile, is_unilateral, default_rest) VALUES
-- Pectoraux
('bench_press', 'Développé Couché', 'Bench Press', 'barbell', 'compound', 'push', '{"chest": 1.0, "triceps": 0.6, "shoulders_front": 0.4}', 0, 180),
('incline_bench', 'Développé Incliné', 'Incline Bench Press', 'barbell', 'compound', 'push', '{"chest": 0.9, "shoulders_front": 0.6, "triceps": 0.5}', 0, 180),
('dumbbell_press', 'Développé Haltères', 'Dumbbell Press', 'dumbbell', 'compound', 'push', '{"chest": 1.0, "triceps": 0.5, "shoulders_front": 0.4}', 0, 120),
('cable_fly', 'Écarté Poulie', 'Cable Fly', 'cable', 'isolation', 'push', '{"chest": 1.0}', 0, 60),
('dips', 'Dips', 'Dips', 'bodyweight', 'compound', 'push', '{"chest": 0.8, "triceps": 0.8, "shoulders_front": 0.4}', 0, 120),

-- Dos
('deadlift', 'Soulevé de Terre', 'Deadlift', 'barbell', 'compound', 'pull', '{"back_lats": 0.8, "lower_back": 1.0, "glutes": 0.8, "hamstrings": 0.7, "traps": 0.5, "forearms": 0.4}', 0, 180),
('barbell_row', 'Rowing Barre', 'Barbell Row', 'barbell', 'compound', 'pull', '{"back_lats": 1.0, "back_upper": 0.8, "biceps": 0.5, "shoulders_rear": 0.4}', 0, 120),
('pullup', 'Tractions', 'Pull-ups', 'bodyweight', 'compound', 'pull', '{"back_lats": 1.0, "biceps": 0.6, "shoulders_rear": 0.3}', 0, 120),
('lat_pulldown', 'Tirage Vertical', 'Lat Pulldown', 'cable', 'compound', 'pull', '{"back_lats": 1.0, "biceps": 0.5}', 0, 90),
('seated_row', 'Tirage Horizontal', 'Seated Row', 'cable', 'compound', 'pull', '{"back_lats": 0.9, "back_upper": 0.7, "biceps": 0.5}', 0, 90),
('dumbbell_row', 'Rowing Haltère', 'Dumbbell Row', 'dumbbell', 'compound', 'pull', '{"back_lats": 1.0, "back_upper": 0.6, "biceps": 0.5}', 1, 90),

-- Épaules
('overhead_press', 'Développé Militaire', 'Overhead Press', 'barbell', 'compound', 'push', '{"shoulders_front": 1.0, "shoulders_side": 0.5, "triceps": 0.6}', 0, 120),
('lateral_raise', 'Élévations Latérales', 'Lateral Raise', 'dumbbell', 'isolation', 'push', '{"shoulders_side": 1.0}', 0, 60),
('face_pull', 'Face Pull', 'Face Pull', 'cable', 'isolation', 'pull', '{"shoulders_rear": 1.0, "back_upper": 0.5, "traps": 0.4}', 0, 60),
('rear_delt_fly', 'Oiseau', 'Rear Delt Fly', 'dumbbell', 'isolation', 'pull', '{"shoulders_rear": 1.0}', 0, 60),

-- Bras
('barbell_curl', 'Curl Barre', 'Barbell Curl', 'barbell', 'isolation', 'pull', '{"biceps": 1.0, "forearms": 0.3}', 0, 60),
('dumbbell_curl', 'Curl Haltères', 'Dumbbell Curl', 'dumbbell', 'isolation', 'pull', '{"biceps": 1.0, "forearms": 0.3}', 1, 60),
('hammer_curl', 'Curl Marteau', 'Hammer Curl', 'dumbbell', 'isolation', 'pull', '{"biceps": 0.8, "forearms": 0.6}', 1, 60),
('tricep_pushdown', 'Extension Triceps Poulie', 'Tricep Pushdown', 'cable', 'isolation', 'push', '{"triceps": 1.0}', 0, 60),
('skull_crusher', 'Barre au Front', 'Skull Crusher', 'ez_bar', 'isolation', 'push', '{"triceps": 1.0}', 0, 60),
('overhead_extension', 'Extension Nuque', 'Overhead Extension', 'dumbbell', 'isolation', 'push', '{"triceps": 1.0}', 0, 60),

-- Jambes
('squat', 'Squat', 'Squat', 'barbell', 'compound', 'legs', '{"quads": 1.0, "glutes": 0.7, "hamstrings": 0.4, "lower_back": 0.3}', 0, 180),
('front_squat', 'Front Squat', 'Front Squat', 'barbell', 'compound', 'legs', '{"quads": 1.0, "glutes": 0.5, "abs": 0.4}', 0, 180),
('leg_press', 'Presse à Cuisses', 'Leg Press', 'machine', 'compound', 'legs', '{"quads": 1.0, "glutes": 0.6}', 0, 120),
('romanian_deadlift', 'Soulevé Jambes Tendues', 'Romanian Deadlift', 'barbell', 'compound', 'legs', '{"hamstrings": 1.0, "glutes": 0.8, "lower_back": 0.5}', 0, 120),
('leg_curl', 'Leg Curl', 'Leg Curl', 'machine', 'isolation', 'legs', '{"hamstrings": 1.0}', 0, 60),
('leg_extension', 'Leg Extension', 'Leg Extension', 'machine', 'isolation', 'legs', '{"quads": 1.0}', 0, 60),
('lunges', 'Fentes', 'Lunges', 'dumbbell', 'compound', 'legs', '{"quads": 0.9, "glutes": 0.8, "hamstrings": 0.4}', 1, 90),
('hip_thrust', 'Hip Thrust', 'Hip Thrust', 'barbell', 'compound', 'legs', '{"glutes": 1.0, "hamstrings": 0.4}', 0, 90),
('calf_raise', 'Mollets Debout', 'Standing Calf Raise', 'machine', 'isolation', 'legs', '{"calves": 1.0}', 0, 60),

-- Core
('plank', 'Planche', 'Plank', 'bodyweight', 'isolation', 'core', '{"abs": 1.0, "obliques": 0.5}', 0, 60),
('cable_crunch', 'Crunch Poulie', 'Cable Crunch', 'cable', 'isolation', 'core', '{"abs": 1.0}', 0, 60),
('hanging_leg_raise', 'Relevé de Jambes Suspendu', 'Hanging Leg Raise', 'bodyweight', 'isolation', 'core', '{"abs": 1.0, "obliques": 0.4}', 0, 60),
('russian_twist', 'Rotation Russe', 'Russian Twist', 'bodyweight', 'isolation', 'core', '{"obliques": 1.0, "abs": 0.5}', 0, 60);

-- ============================================================================
-- FIN DU SCHEMA
-- ============================================================================
