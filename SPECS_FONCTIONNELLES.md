# Spécifications Fonctionnelles - Application Musculation

## 1. Vue d'Ensemble

### 1.1 Vision Produit

> **Mission** : Créer l'application de suivi de musculation la plus rapide et fiable du marché, où la saisie d'une série prend moins de 10 secondes et où aucune donnée n'est jamais perdue.

### 1.2 Principes UX Fondamentaux

| Principe | Description | Métrique |
|----------|-------------|----------|
| **Friction Zéro** | L'utilisateur est fatigué pendant l'effort | Saisie < 10s |
| **Offline-First** | Fonctionne dans un sous-sol sans réseau | 100% fonctionnel offline |
| **Crash-Proof** | Aucune perte de données | Recovery < 500ms |
| **Dark Native** | Mode sombre natif, pas un afterthought | Contraste WCAG AA |

---

## 2. Personas & Scénarios

### 2.1 Personas

#### Persona 1: "Thomas le Sérieux"
- **Profil** : 28 ans, 4 ans de pratique, suit un programme PPL
- **Objectif** : Progression mesurable, records personnels
- **Pain Points** : Apps lentes, perte de données, calculs mentaux
- **Besoin clé** : Pré-remplissage intelligent + détection PR

#### Persona 2: "Marie la Méthodique"
- **Profil** : 35 ans, 2 ans de pratique, coaching online
- **Objectif** : Suivre les instructions de son coach précisément
- **Pain Points** : Ne sait pas combien de plaques mettre
- **Besoin clé** : Calculateur de plaques + templates détaillés

#### Persona 3: "Alex le Busy"
- **Profil** : 42 ans, séances express pendant la pause déjeuner
- **Objectif** : Maximum d'efficacité en minimum de temps
- **Pain Points** : Temps de repos trop longs, oublis d'exercices
- **Besoin clé** : Timer intelligent + progression automatique

### 2.2 User Stories Prioritaires

```
EPIC: Session d'Entraînement
├── US-001: Démarrer une séance rapidement
├── US-002: Logger une série en < 10 secondes
├── US-003: Récupérer une session après crash
├── US-004: Timer de repos automatique
└── US-005: Naviguer entre exercices efficacement

EPIC: Intelligence & Suggestions
├── US-010: Pré-remplissage avec dernières valeurs
├── US-011: Suggestion de surcharge progressive
├── US-012: Détection et célébration des PR
└── US-013: Calcul automatique des plaques

EPIC: Analyse & Progression
├── US-020: Voir l'historique d'un exercice
├── US-021: Visualiser le volume par muscle (heatmap)
├── US-022: Comparer les performances dans le temps
└── US-023: Exporter les données
```

---

## 3. Spécifications Détaillées par Module

### 3.1 Module: Active Session Engine (ASE)

#### 3.1.1 Démarrage de Séance

**Flux Principal :**
```
┌─────────────────────────────────────────────────────────────────┐
│  ÉCRAN: Liste des Templates                                      │
│  ─────────────────────────────────────────────────────────────  │
│                                                                  │
│  [+] Séance Vide           ← Créer une séance sans template     │
│                                                                  │
│  ── RÉCENTS ──                                                   │
│  │ Push Day          │ 5 exercices │ ~45min │ Hier             │
│  │ Pull Day          │ 6 exercices │ ~50min │ Il y a 2j        │
│  │ Legs              │ 5 exercices │ ~55min │ Il y a 3j        │
│                                                                  │
│  ── MES PROGRAMMES ──                                            │
│  │ PPL - Push        │ 6 exercices │ ~60min │                   │
│  │ PPL - Pull        │ 5 exercices │ ~55min │                   │
│  │ PPL - Legs        │ 5 exercices │ ~50min │                   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

**Règles Métier :**
- R1: Une seule séance active à la fois
- R2: Si séance active existe → proposer "Reprendre" ou "Abandonner"
- R3: Création de workout immédiate en DB (status='active')
- R4: Enregistrement de session_state dès le démarrage

#### 3.1.2 Crash Recovery

**Flux de Récupération :**
```
App.onLaunch()
    │
    ▼
┌─────────────────────────────────┐
│ SELECT * FROM session_state    │
│ WHERE user_id = current_user   │
└─────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────┐
│ Session active trouvée ?        │
└─────────────────────────────────┘
    │                    │
   OUI                  NON
    │                    │
    ▼                    ▼
┌─────────────┐    ┌─────────────┐
│ Modal:      │    │ Home normal │
│ "Reprendre  │    └─────────────┘
│  séance ?"  │
└─────────────┘
    │
    ▼
┌─────────────────────────────────┐
│ Restaurer:                      │
│ • Position scroll               │
│ • Exercice/série en cours      │
│ • Timer repos (si valide)       │
│ • Valeurs input en cours       │
└─────────────────────────────────┘
```

**Données Persistées (session_state) :**
| Champ | Description | Mise à jour |
|-------|-------------|-------------|
| current_exercise_idx | Index exercice actuel | À chaque navigation |
| current_set_idx | Index série actuelle | À chaque validation |
| scroll_position | Position Y du scroll | Toutes les 500ms |
| rest_timer_end | Timestamp fin repos | Au démarrage timer |
| input_weight | Poids en cours de saisie | À chaque modification |
| input_reps | Reps en cours de saisie | À chaque modification |

#### 3.1.3 Smart Scroll Navigation

**Comportement :**
```
Validation Série N
    │
    ▼
┌─────────────────────────────────┐
│ Série N+1 existe dans template ?│
└─────────────────────────────────┘
    │                    │
   OUI                  NON
    │                    │
    ▼                    ▼
┌─────────────┐    ┌─────────────────────────┐
│ Scroll vers │    │ Exercice suivant existe?│
│ Série N+1   │    └─────────────────────────┘
│ (smooth,    │         │              │
│  300ms)     │        OUI            NON
└─────────────┘         │              │
                        ▼              ▼
                 ┌─────────────┐  ┌─────────────┐
                 │ Scroll vers │  │ Proposer    │
                 │ Exercice    │  │ "Terminer   │
                 │ suivant     │  │  séance"    │
                 └─────────────┘  └─────────────┘
```

**Configuration Utilisateur :**
- `auto_scroll_enabled`: bool (default: true)
- `auto_scroll_delay`: ms (default: 300)
- `scroll_to_next_exercise`: bool (default: true)

---

### 3.2 Module: Logging Engine

#### 3.2.1 Saisie de Série - Interface

```
┌─────────────────────────────────────────────────────────────────┐
│                       SÉRIE EN COURS                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│     ┌──────────────────┐         ┌──────────────────┐           │
│     │                  │         │                  │           │
│     │       80         │    ×    │       10         │           │
│     │       kg         │         │      reps        │           │
│     │                  │         │                  │           │
│     └──────────────────┘         └──────────────────┘           │
│            │                            │                       │
│     ┌──────┴──────┐              ┌──────┴──────┐               │
│     │ [-5] [-2.5] │              │  [-1]  [+1] │               │
│     │ [+2.5] [+5] │              │  [-5]  [+5] │               │
│     └─────────────┘              └─────────────┘               │
│                                                                  │
│     ┌───────────────────────────────────────────────────────┐   │
│     │  RPE: ○ 6 ○ 7 ○ 8 ● 9 ○ 10                           │   │
│     └───────────────────────────────────────────────────────┘   │
│                                                                  │
│     Tags: [Warm-up] [Failure] [Drop Set] [Myo-reps]             │
│                                                                  │
│     ┌───────────────────────────────────────────────────────┐   │
│     │              ✓  VALIDER SÉRIE                         │   │
│     └───────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

**Interactions :**

| Action | Geste | Feedback |
|--------|-------|----------|
| Modifier poids | Tap bouton +/- | Valeur change + haptic léger |
| Modifier poids (rapide) | Long press +/- | Incrémentation continue |
| Modifier poids (précis) | Tap sur valeur | Clavier numérique |
| Modifier reps | Tap bouton +/- | Valeur change + haptic léger |
| Sélectionner RPE | Tap sur valeur | Sélection + haptic |
| Toggle tag | Tap sur tag | Toggle état + haptic |
| Valider série | Tap bouton vert | Haptic fort + scroll |

#### 3.2.2 Pré-remplissage Intelligent

**Algorithme :**
```python
def get_suggested_values(user_id, exercise_id, set_number):
    # 1. Chercher la dernière séance avec cet exercice
    last_set = query("""
        SELECT weight, reps, rpe FROM sets
        WHERE user_id = :user_id
        AND exercise_id = :exercise_id
        AND (tags & 1) = 0  -- Pas warmup
        AND deleted_at IS NULL
        ORDER BY performed_at DESC
        LIMIT 1
    """)

    if not last_set:
        return default_values(exercise_id)

    # 2. Appliquer surcharge progressive si activée
    if user.auto_progressive_enabled:
        suggested_weight = round_to_increment(
            last_set.weight * (1 + user.progressive_rate),
            increment=2.5 if user.weight_unit == 'kg' else 5
        )
    else:
        suggested_weight = last_set.weight

    return {
        'weight': suggested_weight,
        'reps': last_set.reps,
        'rpe': last_set.rpe
    }
```

**Options Surcharge Progressive :**
- Désactivée (valeurs identiques)
- +2.5% (default)
- +5%
- Personnalisée (0.5% - 10%)

#### 3.2.3 Typologie des Séries (Tags)

| Tag | Bit | Effet sur Calculs | UI |
|-----|-----|-------------------|-----|
| **Warm-up** | 0b00000001 | Exclu du volume, 1RM, stats | Badge gris |
| **Failure** | 0b00000010 | Flag pour analyse | Badge rouge |
| **Drop Set** | 0b00000100 | Série liée à précédente | Badge orange |
| **Myo-reps** | 0b00001000 | Comptage spécial reps | Badge violet |
| **PR** | 0b00010000 | Auto-détecté | Badge doré + animation |
| **Assisted** | 0b00100000 | Note informative | Badge bleu |
| **Paused** | 0b01000000 | Note informative | Badge cyan |

**Combinaisons Valides :**
- Warm-up : exclusif (ne peut pas être combiné)
- Failure + Drop Set : série d'échec suivie de drop
- Myo-reps : implique plusieurs "mini-séries"

#### 3.2.4 Gestion Unilatéral / Haltères

**Paramètre Utilisateur :**
```
Settings > Préférences > Affichage Poids Haltères
├── ● Par main (ex: "12 kg" = 12 kg dans chaque main)
└── ○ Total (ex: "24 kg" = 12 kg dans chaque main)
```

**Logique de Normalisation :**
```python
def save_set(exercise, input_weight, display_mode):
    if exercise.is_unilateral:
        if display_mode == 'total':
            # User a saisi le total → diviser par 2 pour stockage
            db_weight = input_weight / 2
        else:
            # User a saisi par main → stocker tel quel
            db_weight = input_weight
    else:
        db_weight = input_weight

    return db.insert(weight=db_weight)

def calculate_volume(set):
    if exercise.is_unilateral:
        # Volume = poids par main × 2 × reps
        return set.weight * 2 * set.reps
    else:
        return set.weight * set.reps
```

**Affichage Cohérent :**
```
Exercice: Curl Haltère (is_unilateral=true)
DB stocke: weight=12 (par main)

Si display_mode='per_hand':
  Affiche: "12 kg × 10"
  Sous-titre: "Volume: 240 kg"

Si display_mode='total':
  Affiche: "24 kg × 10"
  Sous-titre: "Volume: 240 kg"
```

---

### 3.3 Module: Outils Intégrés

#### 3.3.1 Calculateur de Plaques

**Interface :**
```
┌─────────────────────────────────────────────────────────────────┐
│                    CALCULATEUR DE PLAQUES                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   Poids cible: [ 100  ] kg       Barre: [ 20 ] kg               │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │                                                         │   │
│   │      ╔═══╗                             ╔═══╗            │   │
│   │   ┌──╢   ║──────────║ ║──────────╢   ║──┐           │   │
│   │   │  ╚═══╝          ║ ║          ╚═══╝  │           │   │
│   │   │   20            ║ ║            20   │           │   │
│   │   │  ╔═══╗          ║ ║          ╔═══╗  │           │   │
│   │   └──╢   ║──────────║ ║──────────╢   ║──┘           │   │
│   │      ╚═══╝                             ╚═══╝            │   │
│   │       20                                 20             │   │
│   │                                                         │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│   PAR CÔTÉ:                                                      │
│   • 1 × 20 kg (rouge)                                           │
│   • 1 × 20 kg (bleu)                                            │
│   ─────────────────                                              │
│   Total par côté: 40 kg                                          │
│   Total barre: 100 kg ✓                                         │
│                                                                  │
│   ⚠️ Plaques suggérées. Ajustez selon disponibilité.            │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

**Algorithme :**
```python
def calculate_plates(target_weight, bar_weight, available_plates):
    """
    Calcule les plaques à mettre de chaque côté de la barre.

    Args:
        target_weight: Poids total souhaité
        bar_weight: Poids de la barre (20kg standard)
        available_plates: Liste de tuples (poids, quantité_disponible)

    Returns:
        Liste des plaques par côté, ordonnées de la plus lourde
    """
    weight_per_side = (target_weight - bar_weight) / 2

    if weight_per_side < 0:
        return Error("Poids cible inférieur au poids de la barre")

    # Trier les plaques par poids décroissant
    plates_sorted = sorted(available_plates, key=lambda x: -x[0])

    result = []
    remaining = weight_per_side

    for plate_weight, max_qty in plates_sorted:
        # Combien de cette plaque peut-on mettre ?
        # (max = quantité dispo / 2 car on a besoin des 2 côtés)
        max_per_side = max_qty // 2

        qty_needed = int(remaining // plate_weight)
        qty_to_use = min(qty_needed, max_per_side)

        if qty_to_use > 0:
            result.append((plate_weight, qty_to_use))
            remaining -= plate_weight * qty_to_use

    if remaining > 0.01:  # Tolérance pour erreurs float
        return Warning(f"Impossible d'atteindre exactement. Reste: {remaining}kg")

    return result
```

**Personnalisation des Plaques :**
```
Settings > Mes Plaques
┌─────────────────────────────────────────┐
│ Plaque    │ Quantité │ Couleur │ Actif │
├───────────┼──────────┼─────────┼───────┤
│ 25 kg     │    2     │  Rouge  │  ✓   │
│ 20 kg     │    4     │  Bleu   │  ✓   │
│ 15 kg     │    2     │  Jaune  │  ✓   │
│ 10 kg     │    4     │  Vert   │  ✓   │
│ 5 kg      │    4     │  Blanc  │  ✓   │
│ 2.5 kg    │    4     │  Noir   │  ✓   │
│ 1.25 kg   │    4     │  Gris   │  ✓   │
│ [+ Ajouter plaque]                      │
└─────────────────────────────────────────┘
```

#### 3.3.2 Minuteur de Repos

**Comportement :**

```
┌─────────────────────────────────────────────────────────────────┐
│                      FLUX MINUTEUR                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   Validation Série                                               │
│         │                                                        │
│         ▼                                                        │
│   ┌─────────────────────┐                                       │
│   │ Récupérer durée     │                                       │
│   │ repos pour cet      │                                       │
│   │ exercice            │                                       │
│   └─────────────────────┘                                       │
│         │                                                        │
│         ▼                                                        │
│   ┌─────────────────────┐                                       │
│   │ Démarrer timer      │                                       │
│   │ (auto ou manuel)    │                                       │
│   └─────────────────────┘                                       │
│         │                                                        │
│         ├─── T-10s: Notification "Bientôt prêt"                 │
│         │           Vibration légère                            │
│         │                                                        │
│         └─── T-0s: Notification "C'est parti!"                  │
│                    Vibration forte × 2                           │
│                    Son (si activé)                               │
│                                                                  │
│   Actions disponibles pendant timer:                             │
│   • [+30s] Ajouter 30 secondes                                  │
│   • [Skip] Passer le repos                                      │
│   • [Pause] Mettre en pause                                     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

**Configuration par Exercice :**
```python
rest_presets = {
    'compound_heavy': 180,    # Squat, Deadlift, Bench
    'compound_medium': 120,   # Rows, OHP
    'isolation': 60,          # Curls, Extensions
    'custom': user_defined
}

def get_rest_duration(exercise):
    # Priorité: personnalisé > exercice > catégorie > défaut
    if user_exercise_settings.custom_rest:
        return user_exercise_settings.custom_rest
    if exercise.default_rest:
        return exercise.default_rest
    return rest_presets.get(exercise.category, 90)
```

**Background Timer :**
- Timer continue même si app en background
- Notification système à T-10s et T-0s
- Stockage de `rest_timer_end` en DB pour crash recovery

---

### 3.4 Module: Analytics

#### 3.4.1 Calcul 1RM Dynamique (Hybride)

**Formules :**
```python
def calculate_1rm(weight, reps, rpe=None):
    """
    Calcule le 1RM estimé avec une approche hybride.

    Formules utilisées:
    - Epley (1988): 1RM = w × (1 + r/30)
    - Brzycki (1993): 1RM = w × 36 / (37 - r)

    Args:
        weight: Poids soulevé
        reps: Nombre de répétitions
        rpe: Rate of Perceived Exertion (optionnel, 1-10)

    Returns:
        1RM estimé
    """
    if reps <= 0:
        return 0

    if reps == 1:
        return weight

    # Choix de la formule selon le nombre de reps
    if reps <= 10:
        # Epley: plus précis pour charges lourdes
        base_1rm = weight * (1 + reps / 30)
    else:
        # Brzycki: plus conservateur pour séries longues
        base_1rm = weight * 36 / (37 - reps)

    # Ajustement RPE si fourni
    if rpe is not None and rpe > 0:
        # Conversion RPE → % du max
        # RPE 10 = 100%, RPE 9 = ~96%, RPE 8 = ~92%, etc.
        rpe_factor = 1 + (10 - rpe) * 0.04
        base_1rm *= rpe_factor

    return round(base_1rm, 1)
```

**Table de Conversion RPE :**
| RPE | Reps en Réserve | % du 1RM |
|-----|-----------------|----------|
| 10 | 0 | 100% |
| 9.5 | 0-1 | 98% |
| 9 | 1 | 96% |
| 8.5 | 1-2 | 94% |
| 8 | 2 | 92% |
| 7.5 | 2-3 | 90% |
| 7 | 3 | 88% |

#### 3.4.2 Détection de Surcharge Progressive

**Vecteurs d'Amélioration :**
```python
def detect_progress(user_id, exercise_id, current_workout_id):
    """
    Détecte l'amélioration sur 3 vecteurs.

    Returns:
        dict avec les améliorations détectées
    """
    # Récupérer les performances de la séance actuelle
    current = get_session_stats(current_workout_id, exercise_id)

    # Récupérer les performances de la dernière séance
    previous = get_last_session_stats(user_id, exercise_id)

    if not previous:
        return {'is_first_time': True}

    improvements = {}

    # 1. INTENSITÉ (Poids max)
    if current.max_weight > previous.max_weight:
        improvements['intensity'] = {
            'type': 'weight',
            'previous': previous.max_weight,
            'current': current.max_weight,
            'delta': current.max_weight - previous.max_weight,
            'delta_pct': (current.max_weight - previous.max_weight) / previous.max_weight * 100
        }

    # 2. VOLUME (Tonnage total)
    if current.total_volume > previous.total_volume:
        improvements['volume'] = {
            'type': 'volume',
            'previous': previous.total_volume,
            'current': current.total_volume,
            'delta': current.total_volume - previous.total_volume,
            'delta_pct': (current.total_volume - previous.total_volume) / previous.total_volume * 100
        }

    # 3. DENSITÉ (Volume / Temps)
    current_density = current.total_volume / current.duration_mins
    previous_density = previous.total_volume / previous.duration_mins

    if current_density > previous_density:
        improvements['density'] = {
            'type': 'density',
            'previous': previous_density,
            'current': current_density,
            'delta_pct': (current_density - previous_density) / previous_density * 100
        }

    return improvements
```

#### 3.4.3 Heatmap Musculaire

**Calcul du Volume Pondéré :**
```python
def calculate_muscle_heatmap(user_id, date_range):
    """
    Calcule le volume pondéré par groupe musculaire.

    Le muscle_profile de chaque exercice contient des pondérations:
    Ex: Squat = {"quads": 1.0, "glutes": 0.7, "hamstrings": 0.4}

    Returns:
        dict {muscle_id: weighted_volume}
    """
    query = """
    SELECT
        mg.id as muscle_id,
        SUM(
            s.volume * CAST(json_extract(e.muscle_profile, '$.' || mg.id) AS REAL)
        ) as weighted_volume
    FROM sets s
    JOIN exercises e ON e.id = s.exercise_id
    CROSS JOIN muscle_groups mg
    WHERE s.user_id = :user_id
    AND s.performed_at BETWEEN :start_date AND :end_date
    AND (s.tags & 1) = 0  -- Exclure warmup
    AND s.deleted_at IS NULL
    AND json_extract(e.muscle_profile, '$.' || mg.id) IS NOT NULL
    GROUP BY mg.id
    """

    results = db.execute(query, {
        'user_id': user_id,
        'start_date': date_range.start,
        'end_date': date_range.end
    })

    # Normaliser pour la heatmap (0-100%)
    max_volume = max(r.weighted_volume for r in results)

    return {
        r.muscle_id: {
            'absolute': r.weighted_volume,
            'normalized': r.weighted_volume / max_volume * 100,
            'intensity': categorize_intensity(r.weighted_volume / max_volume)
        }
        for r in results
    }

def categorize_intensity(normalized_value):
    """Catégorise l'intensité pour l'affichage."""
    if normalized_value >= 0.8:
        return 'very_high'  # Rouge intense
    elif normalized_value >= 0.6:
        return 'high'       # Orange
    elif normalized_value >= 0.4:
        return 'medium'     # Jaune
    elif normalized_value >= 0.2:
        return 'low'        # Vert clair
    else:
        return 'very_low'   # Gris
```

**Affichage SVG Heatmap :**
```xml
<svg viewBox="0 0 200 400">
  <!-- Corps humain stylisé -->
  <path id="path_chest" d="..." fill="var(--muscle-chest-color)" />
  <path id="path_quads" d="..." fill="var(--muscle-quads-color)" />
  <!-- etc. -->

  <style>
    :root {
      --intensity-very-high: #FF4444;
      --intensity-high: #FF8844;
      --intensity-medium: #FFCC44;
      --intensity-low: #88CC44;
      --intensity-very-low: #444444;
    }
  </style>
</svg>
```

---

## 4. Règles de Validation

### 4.1 Validation des Séries

| Champ | Règle | Message d'erreur |
|-------|-------|------------------|
| weight | >= 0 | "Le poids ne peut pas être négatif" |
| weight | <= 1000 | "Poids anormalement élevé. Confirmer ?" |
| reps | >= 0 | "Les reps ne peuvent pas être négatives" |
| reps | <= 100 | "Nombre de reps anormalement élevé. Confirmer ?" |
| rpe | 1-10 ou null | "RPE doit être entre 1 et 10" |

### 4.2 Validation des Séances

| Règle | Comportement |
|-------|--------------|
| Séance sans série | Warning "Séance vide. Supprimer ?" |
| Séance > 4h | Warning "Séance très longue. Terminer ?" |
| Séance avec exercice incomplet | Proposer de compléter ou ignorer |

---

## 5. Notifications & Feedback

### 5.1 Haptic Feedback

```swift
// iOS Implementation
enum HapticType {
    case setValidated      // .success
    case personalRecord    // .success + custom pattern
    case restTimerEnd      // .warning × 2
    case error             // .error
    case scroll            // .selectionChanged
}

func triggerHaptic(_ type: HapticType) {
    switch type {
    case .setValidated:
        UINotificationFeedbackGenerator().notificationOccurred(.success)

    case .personalRecord:
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            generator.impactOccurred()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            generator.impactOccurred()
        }

    case .restTimerEnd:
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            generator.notificationOccurred(.warning)
        }

    case .error:
        UINotificationFeedbackGenerator().notificationOccurred(.error)

    case .scroll:
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
```

### 5.2 Notifications Push

| Événement | Timing | Message |
|-----------|--------|---------|
| Repos terminé | T-0 | "⏱ Repos terminé ! C'est reparti 💪" |
| Repos bientôt | T-10s | "10 secondes..." |
| PR détecté | Immédiat | "🏆 Nouveau record : Squat 120kg !" |
| Séance abandonnée | +2h inactif | "Séance en pause. Reprendre ?" |

---

## 6. Accessibilité

### 6.1 Exigences

- [ ] Contraste minimum 4.5:1 (WCAG AA)
- [ ] Tailles touch targets minimum 48×48dp
- [ ] Support VoiceOver / TalkBack
- [ ] Navigation clavier possible
- [ ] Animations réduites si préférence système

### 6.2 Labels Accessibilité

```dart
Semantics(
  label: 'Poids: 80 kilogrammes',
  hint: 'Appuyez pour modifier',
  value: '80',
  child: WeightInput(value: 80),
)

Semantics(
  label: 'Valider la série',
  hint: 'Enregistre 80kg pour 10 répétitions',
  button: true,
  child: ValidateButton(),
)
```

---

## 7. Métriques de Succès

### 7.1 KPIs Produit

| Métrique | Objectif | Critique |
|----------|----------|----------|
| Temps saisie série | < 10s | < 15s |
| Taux crash recovery | 100% | > 99% |
| Séances complétées | > 80% | > 70% |
| Rétention J7 | > 60% | > 50% |
| NPS | > 50 | > 30 |

### 7.2 Métriques Techniques

| Métrique | Objectif | Alerte |
|----------|----------|--------|
| Cold start | < 2s | > 4s |
| TTI (Time to Interactive) | < 3s | > 5s |
| Crash rate | < 0.1% | > 1% |
| Sync success rate | > 99% | < 95% |
| Battery drain/h | < 5% | > 10% |

---

*Document de Spécifications Fonctionnelles v1.0*
*Application Musculation High-Performance*
