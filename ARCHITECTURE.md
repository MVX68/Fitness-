# Architecture Technique - Application Musculation High-Performance

## Vision & Principes Directeurs

### Philosophie "Zero Cognitive Friction"
```
┌─────────────────────────────────────────────────────────────────┐
│  L'utilisateur est FATIGUÉ pendant l'effort.                   │
│  Chaque interaction doit être:                                  │
│    ✓ Rapide (< 10 secondes par série)                          │
│    ✓ Intuitive (pas de réflexion nécessaire)                   │
│    ✓ Résiliente (aucune perte de données)                      │
└─────────────────────────────────────────────────────────────────┘
```

---

## 1. Architecture Globale

### 1.1 Vue d'Ensemble (C4 - Context)

```
                                    ┌──────────────────┐
                                    │   Cloud Sync     │
                                    │   (Firebase/     │
                                    │    Supabase)     │
                                    └────────┬─────────┘
                                             │
                                             │ Sync Queue
                                             │ (When Online)
                                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                        MOBILE APP                                │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐ │
│  │   UI Layer  │  │  Business   │  │    Data Layer           │ │
│  │  (Flutter/  │◄─┤   Logic     │◄─┤  ┌─────────────────┐    │ │
│  │   React     │  │   Layer     │  │  │  SQLite/Realm   │    │ │
│  │   Native)   │  │             │  │  │  (Source of     │    │ │
│  └─────────────┘  └─────────────┘  │  │   Truth)        │    │ │
│                                     │  └─────────────────┘    │ │
│                                     │  ┌─────────────────┐    │ │
│                                     │  │  Sync Queue     │    │ │
│                                     │  │  (Pending Ops)  │    │ │
│                                     │  └─────────────────┘    │ │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 Stack Technologique Recommandée

| Couche | Option A (Cross-Platform) | Option B (Native) |
|--------|---------------------------|-------------------|
| **UI** | Flutter 3.x + Riverpod | SwiftUI / Jetpack Compose |
| **Local DB** | Drift (SQLite) | Realm Swift / Room |
| **State** | Riverpod + Freezed | Combine / Flow |
| **Sync** | Firebase + Cloud Functions | Supabase + Edge Functions |
| **Analytics** | Mixpanel / Amplitude | Custom + BigQuery |

### 1.3 Architecture Offline-First

```
┌─────────────────────────────────────────────────────────────────┐
│                    OFFLINE-FIRST PATTERN                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐ │
│   │  Write   │───▶│  Local   │───▶│  Sync    │───▶│  Remote  │ │
│   │  Action  │    │  SQLite  │    │  Queue   │    │  Server  │ │
│   └──────────┘    └──────────┘    └──────────┘    └──────────┘ │
│        │                │               │               │       │
│        │                │               │               │       │
│        ▼                ▼               ▼               ▼       │
│   ┌──────────────────────────────────────────────────────────┐ │
│   │  1. Toute écriture va D'ABORD en local                   │ │
│   │  2. L'UI reflète immédiatement l'état local              │ │
│   │  3. Une entrée est ajoutée à la Sync Queue               │ │
│   │  4. Le SyncManager traite la queue quand réseau OK       │ │
│   │  5. Résolution de conflits: Last-Write-Wins + Merge      │ │
│   └──────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Modules Principaux

### 2.1 Active Session Engine (ASE)

```
┌─────────────────────────────────────────────────────────────────┐
│                    ACTIVE SESSION ENGINE                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌─────────────────┐                                           │
│   │ SessionState    │ ◄── Persisté en DB à chaque modification  │
│   ├─────────────────┤                                           │
│   │ workout_id      │                                           │
│   │ current_ex_idx  │ ◄── Index exercice actuel                 │
│   │ current_set_idx │ ◄── Index série actuelle                  │
│   │ rest_timer_end  │ ◄── Timestamp fin repos (nullable)        │
│   │ scroll_position │ ◄── Position scroll pour restauration    │
│   │ last_updated    │                                           │
│   └─────────────────┘                                           │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │  CRASH RECOVERY FLOW                                     │   │
│   │  ─────────────────────────────────────────────────────  │   │
│   │  1. App.onLaunch() → Check SessionState.active          │   │
│   │  2. Si actif → Restaurer UI exactement                   │   │
│   │  3. Afficher modal: "Reprendre séance?" (Oui/Abandonner)│   │
│   │  4. Recalculer rest_timer si encore valide              │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

#### Diagramme de Séquence - Validation d'une Série

```
┌──────┐     ┌──────────┐     ┌─────────┐     ┌──────────┐     ┌─────────┐
│ User │     │    UI    │     │ Session │     │ Database │     │  Timer  │
└──┬───┘     └────┬─────┘     └────┬────┘     └────┬─────┘     └────┬────┘
   │              │                │               │                │
   │  Tap ✓       │                │               │                │
   │─────────────▶│                │               │                │
   │              │  validateSet() │               │                │
   │              │───────────────▶│               │                │
   │              │                │  INSERT set   │                │
   │              │                │──────────────▶│                │
   │              │                │               │                │
   │              │                │  Update state │                │
   │              │                │──────────────▶│                │
   │              │                │               │                │
   │              │                │  startTimer() │                │
   │              │                │───────────────────────────────▶│
   │              │                │               │                │
   │  ◀─ Haptic   │◀───────────────│               │                │
   │              │                │               │                │
   │  ◀─ Scroll   │  smartScroll() │               │                │
   │  (auto)      │◀───────────────│               │                │
   │              │                │               │                │
```

### 2.2 Logging Engine

```
┌─────────────────────────────────────────────────────────────────┐
│                      LOGGING ENGINE                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  PRÉ-REMPLISSAGE INTELLIGENT                              │  │
│  │  ─────────────────────────────────────────────────────── │  │
│  │                                                           │  │
│  │  Query: SELECT weight, reps FROM sets                     │  │
│  │         WHERE exercise_id = ? AND user_id = ?             │  │
│  │         AND tags & WARMUP_FLAG = 0                        │  │
│  │         ORDER BY created_at DESC LIMIT 1                  │  │
│  │                                                           │  │
│  │  Progressive Overload Auto:                               │  │
│  │    suggested_weight = last_weight * 1.025                 │  │
│  │    (arrondi au 0.5kg/1lb supérieur)                       │  │
│  │                                                           │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  TAGS SYSTÈME (Bitmask)                                   │  │
│  │  ─────────────────────────────────────────────────────── │  │
│  │                                                           │  │
│  │  const WARMUP     = 0b00000001;  // 1   - Exclu stats    │  │
│  │  const FAILURE    = 0b00000010;  // 2   - Échec muscu.   │  │
│  │  const DROP_SET   = 0b00000100;  // 4   - Drop set       │  │
│  │  const MYO_REPS   = 0b00001000;  // 8   - Myo-reps       │  │
│  │  const PR         = 0b00010000;  // 16  - Record perso   │  │
│  │  const ASSISTED   = 0b00100000;  // 32  - Assisté        │  │
│  │  const PAUSED     = 0b01000000;  // 64  - Pause en bas   │  │
│  │                                                           │  │
│  │  Exemple: série failure + drop = 0b00000110 = 6          │  │
│  │                                                           │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  GESTION UNILATÉRAL                                       │  │
│  │  ─────────────────────────────────────────────────────── │  │
│  │                                                           │  │
│  │  User Setting: weight_display_mode = 'per_hand' | 'total' │  │
│  │                                                           │  │
│  │  Si exercice.is_unilateral = true:                        │  │
│  │    - UI affiche selon préférence user                     │  │
│  │    - DB stocke TOUJOURS: weight_per_unit (par main)       │  │
│  │    - Calcul volume: weight_per_unit * 2 * reps            │  │
│  │                                                           │  │
│  │  Exemple: Curl haltère, user saisit "12kg par main"       │  │
│  │           → DB: weight = 12                               │  │
│  │           → Volume = 12 * 2 * 10 = 240kg                  │  │
│  │                                                           │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 2.3 Outils Intégrés

```
┌─────────────────────────────────────────────────────────────────┐
│                    CALCULATEUR DE PLAQUES                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   Input: target_weight, bar_weight, available_plates[]          │
│                                                                  │
│   Algorithm: Greedy (poids décroissant)                         │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │  function calculatePlates(target, bar, plates):         │   │
│   │      per_side = (target - bar) / 2                      │   │
│   │      result = []                                         │   │
│   │      for plate in sorted(plates, desc):                  │   │
│   │          while per_side >= plate:                        │   │
│   │              result.append(plate)                        │   │
│   │              per_side -= plate                           │   │
│   │      return result  // Plaques par côté                  │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│   Affichage Visuel:                                             │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │     ┌──┐ ┌──┐ ┌────┐ ┌──────┐     ║     ┌──────┐ etc.  │   │
│   │     │5 │ │5 │ │ 10 │ │  20  │     ║     │  20  │        │   │
│   │     └──┘ └──┘ └────┘ └──────┘     ║     └──────┘        │   │
│   │     ◄─────── CÔTÉ GAUCHE ────────►║                      │   │
│   └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│                    MINUTEUR DE REPOS                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │  Configuration par Exercice:                              │ │
│   │                                                           │ │
│   │  rest_presets = {                                         │ │
│   │      'compound_heavy': 180,  // Squat, Deadlift          │ │
│   │      'compound_light': 120,  // Rows, Press              │ │
│   │      'isolation':       60,  // Curls, Extensions        │ │
│   │      'custom': user_defined                               │ │
│   │  }                                                        │ │
│   │                                                           │ │
│   │  Auto-trigger: onSetValidated() → startRestTimer()       │ │
│   │  Notification: Vibration + Son subtil à T-10s et T-0     │ │
│   │  Background: Timer continue même app en background       │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                                                  │
│   UI Component:                                                  │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │          ┌─────────────────────┐                          │ │
│   │          │       2:34          │  ◄── Grand, lisible     │ │
│   │          │   ════════════░░░   │  ◄── Progress bar       │ │
│   │          │  [+30s]  [Skip]     │  ◄── Actions rapides    │ │
│   │          └─────────────────────┘                          │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 3. Synchronisation & Conflits

### 3.1 Sync Queue Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                      SYNC QUEUE TABLE                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   CREATE TABLE sync_queue (                                      │
│       id            INTEGER PRIMARY KEY,                         │
│       entity_type   TEXT,        -- 'set', 'workout', etc.      │
│       entity_id     TEXT,        -- UUID de l'entité            │
│       operation     TEXT,        -- 'INSERT', 'UPDATE', 'DELETE'│
│       payload       TEXT,        -- JSON des données            │
│       created_at    INTEGER,     -- Timestamp création          │
│       attempts      INTEGER DEFAULT 0,                           │
│       last_error    TEXT,                                        │
│       status        TEXT DEFAULT 'pending'                       │
│   );                                                             │
│                                                                  │
│   Status: pending → processing → completed | failed             │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 3.2 Stratégie de Résolution de Conflits

```
┌─────────────────────────────────────────────────────────────────┐
│                   CONFLICT RESOLUTION MATRIX                     │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Scénario                          │ Stratégie                  │
│  ──────────────────────────────────┼─────────────────────────── │
│  Même série modifiée 2 devices     │ Last-Write-Wins (LWW)      │
│  Série créée offline sur 2 devices │ Merge (garder les deux)    │
│  Workout supprimé vs série ajoutée │ Restore workout + série    │
│  Conflit sur statistiques          │ Recalcul côté serveur      │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  LWW Implementation:                                       │  │
│  │                                                           │  │
│  │  if (server.updated_at > local.updated_at) {              │  │
│  │      // Server wins - update local                        │  │
│  │      localDb.update(server.data);                         │  │
│  │  } else {                                                  │  │
│  │      // Local wins - push to server                       │  │
│  │      syncQueue.add(local.data);                           │  │
│  │  }                                                         │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 4. Couche UI/UX

### 4.1 Design System - Mode Sombre

```
┌─────────────────────────────────────────────────────────────────┐
│                    DARK THEME PALETTE                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   // Couleurs Principales                                        │
│   $background-primary:    #0D0D0D;   // Noir profond            │
│   $background-secondary:  #1A1A1A;   // Cartes, modals          │
│   $background-tertiary:   #262626;   // Inputs, boutons         │
│                                                                  │
│   // Accents                                                     │
│   $accent-primary:        #00D4AA;   // Vert succès/validation  │
│   $accent-secondary:      #FF6B35;   // Orange PR/records       │
│   $accent-danger:         #FF4757;   // Rouge échec/suppression │
│   $accent-warning:        #FFBE0B;   // Jaune avertissement     │
│                                                                  │
│   // Texte                                                       │
│   $text-primary:          #FFFFFF;   // Titres, valeurs         │
│   $text-secondary:        #A0A0A0;   // Labels, hints           │
│   $text-disabled:         #4A4A4A;   // Désactivé               │
│                                                                  │
│   // Règles                                                      │
│   - Contraste minimum: 4.5:1 (WCAG AA)                          │
│   - Pas de blanc pur sur fond noir (fatigue oculaire)           │
│   - Tailles touch targets: minimum 48x48dp                       │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 Feedback Haptique

```
┌─────────────────────────────────────────────────────────────────┐
│                    HAPTIC FEEDBACK MAPPING                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   Action                    │ Pattern Haptique                  │
│   ──────────────────────────┼────────────────────────────────── │
│   Validation série          │ Success (1 vibration nette)       │
│   Record Personnel (PR)     │ Heavy Impact + 3x light           │
│   Fin repos                 │ 2x medium vibrations              │
│   Erreur/Annulation         │ Error (3x rapides)                │
│   Navigation scroll         │ Selection tick (léger)            │
│   Long press menu           │ Rigid impact                       │
│                                                                  │
│   Implementation (Flutter):                                      │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │  HapticFeedback.heavyImpact();    // PR                   │ │
│   │  HapticFeedback.mediumImpact();   // Validation           │ │
│   │  HapticFeedback.selectionClick(); // Navigation           │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                                                  │
│   Implementation (iOS Native):                                   │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │  let generator = UINotificationFeedbackGenerator()        │ │
│   │  generator.notificationOccurred(.success)                 │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.3 Layout Session Active

```
┌─────────────────────────────────────────────────────────────────┐
│ ◀ Séance                                    ⋮ Menu │ 12:34 PM  │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  SQUAT                                              4/5 ▼ │  │
│  │  ─────────────────────────────────────────────────────── │  │
│  │                                                           │  │
│  │  ┌─────────────────────────────────────────────────────┐ │  │
│  │  │  Série 1    ✓ 100kg × 8      [Warm-up]             │ │  │
│  │  └─────────────────────────────────────────────────────┘ │  │
│  │  ┌─────────────────────────────────────────────────────┐ │  │
│  │  │  Série 2    ✓ 120kg × 6                             │ │  │
│  │  └─────────────────────────────────────────────────────┘ │  │
│  │  ┌─────────────────────────────────────────────────────┐ │  │
│  │  │  Série 3    ● EN COURS                              │ │  │
│  │  │  ┌─────────┐  ┌─────────┐  ┌─────────┐             │ │  │
│  │  │  │  120    │  │   ×     │  │    6    │   [✓]       │ │  │
│  │  │  │   kg    │  │         │  │  reps   │   Valid     │ │  │
│  │  │  └────▲────┘  └─────────┘  └────▲────┘             │ │  │
│  │  │       │                         │                   │ │  │
│  │  │    [-2.5] [+2.5]            [-1] [+1]              │ │  │
│  │  │                                                     │ │  │
│  │  │  Tags: [Failure] [Drop] [Myo] [Warm]               │ │  │
│  │  └─────────────────────────────────────────────────────┘ │  │
│  │  ┌─────────────────────────────────────────────────────┐ │  │
│  │  │  Série 4    ○ 120kg × 6 (suggéré)                  │ │  │
│  │  └─────────────────────────────────────────────────────┘ │  │
│  │                                                           │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                      REST TIMER                            │  │
│  │                        2:34                                │  │
│  │              ════════════════░░░░░░                       │  │
│  │              [+30s]              [Skip]                    │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                  │
│  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐  ┌──────┐             │
│  │Plaqu.│  │ 1RM  │  │Notes │  │Histo.│  │ ... │              │
│  └──────┘  └──────┘  └──────┘  └──────┘  └──────┘             │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 5. Structure du Projet (Flutter)

```
lib/
├── main.dart
├── app/
│   ├── app.dart
│   └── routes.dart
│
├── core/
│   ├── constants/
│   │   ├── app_colors.dart
│   │   ├── app_typography.dart
│   │   └── haptic_patterns.dart
│   ├── database/
│   │   ├── database.dart          # Drift database definition
│   │   ├── daos/
│   │   │   ├── exercise_dao.dart
│   │   │   ├── workout_dao.dart
│   │   │   └── set_dao.dart
│   │   └── tables/
│   │       ├── exercises.dart
│   │       ├── workouts.dart
│   │       └── sets.dart
│   ├── sync/
│   │   ├── sync_manager.dart
│   │   ├── sync_queue.dart
│   │   └── conflict_resolver.dart
│   └── utils/
│       ├── date_utils.dart
│       └── weight_utils.dart
│
├── features/
│   ├── session/
│   │   ├── data/
│   │   │   └── session_repository.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── active_session.dart
│   │   │   └── usecases/
│   │   │       ├── validate_set.dart
│   │   │       └── restore_session.dart
│   │   └── presentation/
│   │       ├── providers/
│   │       │   └── session_provider.dart
│   │       ├── widgets/
│   │       │   ├── set_input_card.dart
│   │       │   ├── rest_timer.dart
│   │       │   └── exercise_card.dart
│   │       └── screens/
│   │           └── active_session_screen.dart
│   │
│   ├── analytics/
│   │   ├── data/
│   │   ├── domain/
│   │   │   └── usecases/
│   │   │       ├── calculate_1rm.dart
│   │   │       ├── calculate_volume.dart
│   │   │       └── generate_heatmap.dart
│   │   └── presentation/
│   │
│   └── tools/
│       ├── plate_calculator/
│       └── rest_timer/
│
└── shared/
    ├── widgets/
    │   ├── haptic_button.dart
    │   └── numeric_input.dart
    └── providers/
        └── user_settings_provider.dart
```

---

## 6. Performance & Optimisations

### 6.1 Métriques Cibles

| Métrique | Objectif | Critique |
|----------|----------|----------|
| Cold Start | < 2s | < 4s |
| Validation série (tap→feedback) | < 100ms | < 200ms |
| Restore session (crash recovery) | < 500ms | < 1s |
| Sync queue processing | Background | - |
| Battery drain/hour active | < 5% | < 10% |

### 6.2 Optimisations Clés

```
┌─────────────────────────────────────────────────────────────────┐
│                    PERFORMANCE STRATEGIES                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  1. DATABASE                                                     │
│     • Index sur (workout_id, exercise_id) pour requêtes sets    │
│     • Index sur (user_id, created_at) pour historique           │
│     • Batch inserts pour sync                                    │
│     • WAL mode pour SQLite (concurrent reads)                    │
│                                                                  │
│  2. UI                                                           │
│     • ListView.builder avec itemExtent fixe                      │
│     • Pas de rebuild global (Riverpod select)                    │
│     • Pré-calcul des suggestions au chargement exercice          │
│     • Image caching pour muscle heatmap                          │
│                                                                  │
│  3. MEMORY                                                       │
│     • Dispose timers/streams dans widgets                        │
│     • Lazy loading des exercices non visibles                    │
│     • Limite historique en mémoire (pagination)                  │
│                                                                  │
│  4. BATTERY                                                      │
│     • Sync queue: batch toutes les 30s, pas à chaque write       │
│     • Timer: requestAnimationFrame, pas setInterval              │
│     • GPS/Sensors: off sauf demande explicite                    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 7. Sécurité

```
┌─────────────────────────────────────────────────────────────────┐
│                    SECURITY CONSIDERATIONS                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  LOCAL STORAGE                                                   │
│  • SQLite: chiffrement avec SQLCipher (optionnel)               │
│  • Keychain/Keystore pour tokens d'auth                          │
│  • Pas de données sensibles en SharedPreferences                 │
│                                                                  │
│  SYNC                                                            │
│  • HTTPS only                                                    │
│  • JWT tokens avec refresh rotation                              │
│  • Rate limiting côté serveur                                    │
│  • Validation payload avant insert                               │
│                                                                  │
│  PRIVACY                                                         │
│  • Opt-in analytics                                              │
│  • Export données utilisateur (RGPD)                             │
│  • Suppression compte = suppression données                      │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 8. Roadmap Technique

### Phase 1: MVP Core
- [ ] Database schema + Drift setup
- [ ] Active Session Engine (create, log, finish)
- [ ] Basic UI (dark theme, set input)
- [ ] Local persistence (crash recovery)

### Phase 2: Intelligence
- [ ] Smart pre-fill
- [ ] 1RM calculations
- [ ] Rest timer
- [ ] Plate calculator

### Phase 3: Sync & Cloud
- [ ] Sync queue implementation
- [ ] Firebase/Supabase integration
- [ ] Conflict resolution
- [ ] Multi-device support

### Phase 4: Analytics
- [ ] Volume/tonnage tracking
- [ ] Muscle heatmap
- [ ] Progress charts
- [ ] PR detection & celebration

---

*Document généré pour l'architecture de l'application Musculation High-Performance*
*Version: 1.0 | Date: 2024*
