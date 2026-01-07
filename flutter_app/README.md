# Iron Log - Flutter MVP

Application de musculation haute performance avec le principe de "Friction Cognitive Zéro".

## Fonctionnalités MVP

- [x] Base de données SQLite locale (Drift)
- [x] Mode sombre natif
- [x] Saisie rapide de séries (< 10 secondes)
- [x] Timer de repos auto-déclenché
- [x] Pré-remplissage intelligent avec surcharge progressive
- [x] Tags de séries (Warm-up, Failure, Drop Set, Myo-reps)
- [x] Crash recovery (session state persisté)
- [x] Feedback haptique
- [x] Support unilatéral (poids par main)
- [x] **iOS Live Activities (Dynamic Island)** - Timer visible sur l'écran de verrouillage et dans la Dynamic Island

## Prérequis

- Flutter 3.2.0 ou supérieur
- Dart 3.2.0 ou supérieur

## Installation

```bash
cd flutter_app

# Installer les dépendances
flutter pub get

# Générer les fichiers Drift
dart run build_runner build --delete-conflicting-outputs

# Lancer l'application
flutter run
```

## Structure du Projet

```
lib/
├── main.dart                 # Point d'entrée
├── app.dart                  # Configuration MaterialApp
│
├── core/
│   ├── constants/
│   │   ├── app_theme.dart    # Thème sombre
│   │   └── app_constants.dart # Constantes (tags, repos, etc.)
│   ├── database/
│   │   ├── database.dart     # Configuration Drift
│   │   └── tables/           # Définitions des tables
│   └── utils/
│       ├── haptics.dart      # Feedback haptique
│       └── calculations.dart # 1RM, volume, plaques
│
├── features/
│   ├── home/                 # Écran d'accueil
│   └── session/              # Session d'entraînement
│       └── presentation/
│           ├── providers/    # Riverpod state
│           ├── screens/      # Écrans
│           └── widgets/      # Composants UI
│
└── shared/
    └── widgets/              # Widgets partagés
```

## Génération du Code

Ce projet utilise `build_runner` pour générer le code Drift :

```bash
# Génération unique
dart run build_runner build

# Watch mode (développement)
dart run build_runner watch
```

## Architecture

### Offline-First
- SQLite comme source de vérité
- Toutes les opérations sont locales d'abord
- Sync queue pour synchronisation future

### State Management (Riverpod)
- `activeSessionProvider` : État de la session en cours
- `restTimerProvider` : Timer de repos
- `exercisesProvider` : Liste des exercices

### Crash Recovery
- `session_state` table persiste l'état de l'UI
- Position de scroll, inputs en cours, timer

### iOS Live Activities (Dynamic Island)
Le timer de repos s'affiche dans la Dynamic Island (iPhone 14 Pro+) et sur l'écran de verrouillage (iOS 16.1+).

```
┌─────────────────────────────────────┐
│  Dynamic Island (Expanded)          │
│  ┌─────────────────────────────┐   │
│  │ ⏱ Repos          Série 3   │   │
│  │         2:34                │   │
│  │  ═══════════════░░░░       │   │
│  │     Développé Couché        │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

**Configuration requise:** Voir `ios/LIVE_ACTIVITIES_SETUP.md`

## Formules de Calcul

### 1RM Hybride
- **Reps ≤ 10** : Epley → `1RM = W × (1 + R/30)`
- **Reps > 10** : Brzycki → `1RM = W × 36 / (37 - R)`

### Volume
- Standard : `V = Poids × Reps`
- Unilatéral : `V = Poids × 2 × Reps`

## Personnalisation

### Thème
Modifier `lib/core/constants/app_theme.dart` pour les couleurs.

### Exercices
Les exercices sont seedés dans `database.dart` → `_seedData()`.

## Roadmap MVP → V1

- [ ] Synchronisation cloud (Firebase/Supabase)
- [ ] Calculateur de plaques visuel
- [ ] Heatmap musculaire
- [ ] Graphiques de progression
- [ ] Templates de séances
- [ ] Export des données

## Licence

Projet privé - Tous droits réservés
