# Algorithmes & Formules - Application Musculation

## Table des Matières

1. [Calcul du 1RM (One Rep Max)](#1-calcul-du-1rm)
2. [Surcharge Progressive](#2-surcharge-progressive)
3. [Calculateur de Plaques](#3-calculateur-de-plaques)
4. [Volume & Tonnage](#4-volume--tonnage)
5. [Heatmap Musculaire](#5-heatmap-musculaire)
6. [Détection de Records](#6-détection-de-records)
7. [Pré-remplissage Intelligent](#7-pré-remplissage-intelligent)
8. [Résolution de Conflits Sync](#8-résolution-de-conflits-sync)

---

## 1. Calcul du 1RM

### 1.1 Approche Hybride

Notre système utilise une approche hybride qui sélectionne la formule optimale selon le nombre de répétitions.

```
┌─────────────────────────────────────────────────────────────────┐
│                    ARBRE DE DÉCISION 1RM                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│                        Reps effectuées                           │
│                              │                                   │
│              ┌───────────────┼───────────────┐                  │
│              │               │               │                  │
│           Reps = 1      Reps ≤ 10       Reps > 10              │
│              │               │               │                  │
│              ▼               ▼               ▼                  │
│         ┌────────┐     ┌──────────┐    ┌──────────┐            │
│         │ Direct │     │  EPLEY   │    │ BRZYCKI  │            │
│         │ 1RM =  │     │ (1988)   │    │ (1993)   │            │
│         │ Weight │     └──────────┘    └──────────┘            │
│         └────────┘                                              │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 Formule d'Epley (Reps ≤ 10)

**Origine:** Epley, B. (1985). *Poundage Chart*. Boyd Epley Workout.

**Formule:**
```
1RM = W × (1 + R/30)
```

**Où:**
- W = Poids soulevé (kg ou lb)
- R = Nombre de répétitions

**Implémentation:**
```typescript
function epley1RM(weight: number, reps: number): number {
  if (reps <= 0) return 0;
  if (reps === 1) return weight;
  return weight * (1 + reps / 30);
}
```

**Table de référence (100kg de base):**
| Reps | 1RM Estimé | % du 1RM |
|------|------------|----------|
| 1 | 100.0 | 100% |
| 2 | 106.7 | 94% |
| 3 | 110.0 | 91% |
| 4 | 113.3 | 88% |
| 5 | 116.7 | 86% |
| 6 | 120.0 | 83% |
| 8 | 126.7 | 79% |
| 10 | 133.3 | 75% |

### 1.3 Formule de Brzycki (Reps > 10)

**Origine:** Brzycki, M. (1993). *Strength Testing—Predicting a One-Rep Max from Reps-to-Fatigue*. Journal of Physical Education, Recreation & Dance.

**Formule:**
```
1RM = W × 36 / (37 - R)
```

**Implémentation:**
```typescript
function brzycki1RM(weight: number, reps: number): number {
  if (reps <= 0) return 0;
  if (reps === 1) return weight;
  if (reps >= 37) return weight * 36; // Limite théorique
  return weight * 36 / (37 - reps);
}
```

**Pourquoi Brzycki pour les hautes reps ?**
- Plus conservateur, évite les estimations irréalistes
- Converge vers une limite (reps → 37 = impossible)
- Meilleure précision empirique au-delà de 10 reps

### 1.4 Ajustement RPE

Le RPE (Rate of Perceived Exertion) permet d'affiner l'estimation si la série n'était pas à l'échec.

**Table RPE → % du Max:**
| RPE | RIR (Reps In Reserve) | Facteur |
|-----|----------------------|---------|
| 10 | 0 | 1.00 |
| 9.5 | 0-1 | 1.02 |
| 9 | 1 | 1.04 |
| 8.5 | 1-2 | 1.06 |
| 8 | 2 | 1.08 |
| 7.5 | 2-3 | 1.10 |
| 7 | 3 | 1.12 |
| 6.5 | 3-4 | 1.14 |
| 6 | 4 | 1.16 |

**Implémentation complète:**
```typescript
interface OneRMResult {
  value: number;
  formula: 'epley' | 'brzycki' | 'direct';
  confidence: 'high' | 'medium' | 'low';
}

function calculateOneRM(
  weight: number,
  reps: number,
  rpe?: number
): OneRMResult {
  // Validation
  if (weight <= 0 || reps <= 0) {
    return { value: 0, formula: 'direct', confidence: 'low' };
  }

  // Cas direct
  if (reps === 1) {
    return {
      value: weight,
      formula: 'direct',
      confidence: rpe === 10 ? 'high' : 'medium'
    };
  }

  // Choix de la formule
  let base1RM: number;
  let formula: 'epley' | 'brzycki';

  if (reps <= 10) {
    base1RM = weight * (1 + reps / 30);
    formula = 'epley';
  } else {
    base1RM = weight * 36 / (37 - Math.min(reps, 36));
    formula = 'brzycki';
  }

  // Ajustement RPE
  if (rpe !== undefined && rpe > 0 && rpe < 10) {
    const rpeFactor = 1 + (10 - rpe) * 0.04;
    base1RM *= rpeFactor;
  }

  // Déterminer la confiance
  let confidence: 'high' | 'medium' | 'low';
  if (reps <= 5 && rpe && rpe >= 8) {
    confidence = 'high';
  } else if (reps <= 10) {
    confidence = 'medium';
  } else {
    confidence = 'low';
  }

  return {
    value: Math.round(base1RM * 10) / 10, // Arrondir à 0.1
    formula,
    confidence
  };
}
```

### 1.5 Visualisation des Formules

```
1RM Estimé
    │
180─┤                                    ╱ Epley (dangereusement haut)
    │                                 ╱
160─┤                              ╱
    │                           ╱
140─┤                        ╱────────── Brzycki (plafonné)
    │                     ╱
120─┤──────────────────╱
    │              ╱
100─┤───────────╱
    │
    └───────┬───────┬───────┬───────┬───────┬─── Reps
            5      10      15      20      25
```

---

## 2. Surcharge Progressive

### 2.1 Algorithme de Suggestion

```typescript
interface ProgressiveSuggestion {
  weight: number;
  reps: number;
  source: 'last_session' | 'template' | 'default';
  isProgressive: boolean;
  progressType?: 'weight' | 'reps' | 'both';
}

function getSuggestion(
  userId: string,
  exerciseId: string,
  setNumber: number,
  settings: UserSettings
): ProgressiveSuggestion {
  // 1. Chercher la dernière performance
  const lastSet = getLastWorkingSet(userId, exerciseId);

  if (!lastSet) {
    // Première fois: utiliser les valeurs template ou défaut
    const template = getTemplateDefaults(exerciseId);
    return {
      weight: template?.weight || 20,
      reps: template?.reps || 10,
      source: template ? 'template' : 'default',
      isProgressive: false
    };
  }

  // 2. Appliquer la surcharge progressive si activée
  if (settings.autoProgressiveEnabled) {
    const progressRate = settings.progressiveRate || 0.025; // 2.5%
    const increment = settings.weightUnit === 'kg' ? 2.5 : 5;

    // Calculer le nouveau poids
    let newWeight = lastSet.weight * (1 + progressRate);

    // Arrondir à l'incrément disponible
    newWeight = Math.ceil(newWeight / increment) * increment;

    // Limiter l'augmentation à 10% max par séance
    const maxIncrease = lastSet.weight * 1.10;
    newWeight = Math.min(newWeight, maxIncrease);

    return {
      weight: newWeight,
      reps: lastSet.reps,
      source: 'last_session',
      isProgressive: newWeight > lastSet.weight,
      progressType: 'weight'
    };
  }

  // 3. Sans surcharge auto: proposer les mêmes valeurs
  return {
    weight: lastSet.weight,
    reps: lastSet.reps,
    source: 'last_session',
    isProgressive: false
  };
}
```

### 2.2 Stratégies de Progression

```
┌─────────────────────────────────────────────────────────────────┐
│                  STRATÉGIES DE PROGRESSION                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  LINÉAIRE (Débutant)                                            │
│  ────────────────────                                           │
│  Semaine 1: 60kg × 8                                            │
│  Semaine 2: 62.5kg × 8 (+2.5kg)                                 │
│  Semaine 3: 65kg × 8 (+2.5kg)                                   │
│  Semaine 4: 67.5kg × 8 (+2.5kg)                                 │
│                                                                  │
│  DOUBLE PROGRESSION (Intermédiaire)                             │
│  ─────────────────────────────────                              │
│  Objectif: 3×8-12                                               │
│  Semaine 1: 60kg × 8, 8, 8                                      │
│  Semaine 2: 60kg × 9, 9, 8                                      │
│  Semaine 3: 60kg × 10, 10, 9                                    │
│  Semaine 4: 60kg × 12, 11, 11                                   │
│  Semaine 5: 62.5kg × 8, 8, 8 (reset reps, up weight)           │
│                                                                  │
│  ONDULATION (Avancé)                                            │
│  ────────────────────                                           │
│  Lundi:    80kg × 5 (Force)                                     │
│  Mercredi: 65kg × 12 (Hypertrophie)                            │
│  Vendredi: 72.5kg × 8 (Mixte)                                  │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 2.3 Détection d'Amélioration

```typescript
interface ProgressionVector {
  type: 'intensity' | 'volume' | 'density';
  improved: boolean;
  previousValue: number;
  currentValue: number;
  deltaPercent: number;
}

function analyzeProgression(
  currentSession: SessionStats,
  previousSession: SessionStats
): ProgressionVector[] {
  const vectors: ProgressionVector[] = [];

  // 1. INTENSITÉ (Poids max travaillé)
  vectors.push({
    type: 'intensity',
    improved: currentSession.maxWeight > previousSession.maxWeight,
    previousValue: previousSession.maxWeight,
    currentValue: currentSession.maxWeight,
    deltaPercent: calculateDelta(
      previousSession.maxWeight,
      currentSession.maxWeight
    )
  });

  // 2. VOLUME (Tonnage total)
  vectors.push({
    type: 'volume',
    improved: currentSession.totalVolume > previousSession.totalVolume,
    previousValue: previousSession.totalVolume,
    currentValue: currentSession.totalVolume,
    deltaPercent: calculateDelta(
      previousSession.totalVolume,
      currentSession.totalVolume
    )
  });

  // 3. DENSITÉ (Volume / Temps)
  const prevDensity = previousSession.totalVolume / previousSession.durationMins;
  const currDensity = currentSession.totalVolume / currentSession.durationMins;

  vectors.push({
    type: 'density',
    improved: currDensity > prevDensity,
    previousValue: prevDensity,
    currentValue: currDensity,
    deltaPercent: calculateDelta(prevDensity, currDensity)
  });

  return vectors;
}

function calculateDelta(previous: number, current: number): number {
  if (previous === 0) return current > 0 ? 100 : 0;
  return ((current - previous) / previous) * 100;
}
```

---

## 3. Calculateur de Plaques

### 3.1 Algorithme Greedy

```typescript
interface PlateResult {
  plates: Array<{ weight: number; quantity: number; color?: string }>;
  achievedWeight: number;
  remainder: number;
  isExact: boolean;
}

function calculatePlates(
  targetWeight: number,
  barWeight: number,
  availablePlates: Array<{ weight: number; maxQuantity: number; color?: string }>
): PlateResult {
  // Validation
  if (targetWeight < barWeight) {
    throw new Error(`Poids cible (${targetWeight}) < poids barre (${barWeight})`);
  }

  const weightPerSide = (targetWeight - barWeight) / 2;

  // Trier les plaques par poids décroissant (Greedy)
  const sortedPlates = [...availablePlates].sort((a, b) => b.weight - a.weight);

  const result: PlateResult = {
    plates: [],
    achievedWeight: barWeight,
    remainder: weightPerSide,
    isExact: false
  };

  for (const plate of sortedPlates) {
    // Max par côté = quantité totale / 2 (on a besoin des deux côtés)
    const maxPerSide = Math.floor(plate.maxQuantity / 2);

    // Combien de cette plaque peut-on mettre ?
    const quantityNeeded = Math.floor(result.remainder / plate.weight);
    const quantityToUse = Math.min(quantityNeeded, maxPerSide);

    if (quantityToUse > 0) {
      result.plates.push({
        weight: plate.weight,
        quantity: quantityToUse,
        color: plate.color
      });
      result.remainder -= plate.weight * quantityToUse;
      result.achievedWeight += plate.weight * quantityToUse * 2;
    }
  }

  result.isExact = Math.abs(result.remainder) < 0.01;

  return result;
}
```

### 3.2 Exemple Visuel

```
Entrée: Target = 100kg, Barre = 20kg

Calcul:
  Poids par côté = (100 - 20) / 2 = 40kg

Plaques disponibles: [25, 20, 15, 10, 5, 2.5, 1.25]

Algorithme Greedy:
  - 25kg: 40 / 25 = 1.6 → 1 plaque → reste 15kg
  - 20kg: 15 / 20 = 0.75 → 0 plaque → reste 15kg
  - 15kg: 15 / 15 = 1 → 1 plaque → reste 0kg

Résultat par côté: [25kg, 15kg]

Visualisation:
┌────────────────────────────────────────────────────────────────┐
│                                                                │
│   ┌───┐ ┌─────┐                          ┌─────┐ ┌───┐        │
│   │15 │ │ 25  │════════════════════════│ 25  │ │15 │        │
│   └───┘ └─────┘         BARRE           └─────┘ └───┘        │
│                         20kg                                   │
│                                                                │
│   ◄────── 40kg ──────►          ◄────── 40kg ──────►         │
│                                                                │
│   Total: 20 + 40 + 40 = 100kg ✓                               │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

### 3.3 Gestion des Cas Limites

```typescript
function calculatePlatesWithFallback(
  targetWeight: number,
  barWeight: number,
  availablePlates: PlateConfig[]
): PlateResult & { suggestions?: number[] } {
  const result = calculatePlates(targetWeight, barWeight, availablePlates);

  if (!result.isExact) {
    // Proposer des alternatives proches
    const suggestions = findAlternativeWeights(
      targetWeight,
      barWeight,
      availablePlates,
      range: 5 // ±5kg
    );

    return {
      ...result,
      suggestions
    };
  }

  return result;
}

function findAlternativeWeights(
  target: number,
  bar: number,
  plates: PlateConfig[],
  range: number
): number[] {
  const alternatives: number[] = [];

  for (let delta = -range; delta <= range; delta += 0.5) {
    const testTarget = target + delta;
    if (testTarget <= bar) continue;

    const result = calculatePlates(testTarget, bar, plates);
    if (result.isExact) {
      alternatives.push(testTarget);
    }
  }

  // Trier par proximité au target
  return alternatives.sort((a, b) =>
    Math.abs(a - target) - Math.abs(b - target)
  );
}
```

---

## 4. Volume & Tonnage

### 4.1 Formules de Base

```
Volume d'une série (kg):
───────────────────────
V = Poids × Reps

Volume pour exercice unilatéral:
────────────────────────────────
V = Poids_par_main × 2 × Reps

Volume pondéré (avec tags):
───────────────────────────
V = { 0                          si tag WARMUP
    { Poids × Reps × multiplicateur   sinon

Multiplicateurs:
  - Standard: 1.0
  - Drop Set: 0.8 (fatigue préalable)
  - Myo-reps: somme des mini-séries
```

### 4.2 Implémentation

```typescript
interface SetVolumeResult {
  rawVolume: number;        // Volume brut
  effectiveVolume: number;  // Volume effectif (ajusté)
  isExcluded: boolean;      // Exclu des stats (warmup)
  multiplier: number;       // Multiplicateur appliqué
}

const TAG_WARMUP = 0b00000001;
const TAG_DROP_SET = 0b00000100;
const TAG_MYO_REPS = 0b00001000;

function calculateSetVolume(
  weight: number,
  reps: number,
  tags: number,
  isUnilateral: boolean
): SetVolumeResult {
  // Volume brut
  const rawVolume = isUnilateral
    ? weight * 2 * reps
    : weight * reps;

  // Exclusion warmup
  if (tags & TAG_WARMUP) {
    return {
      rawVolume,
      effectiveVolume: 0,
      isExcluded: true,
      multiplier: 0
    };
  }

  // Multiplicateurs selon les tags
  let multiplier = 1.0;

  if (tags & TAG_DROP_SET) {
    multiplier = 0.8; // Drop sets: fatigue initiale
  }

  // Myo-reps: calculé différemment (somme des mini-séries)
  // Le volume est calculé au niveau agrégé

  return {
    rawVolume,
    effectiveVolume: rawVolume * multiplier,
    isExcluded: false,
    multiplier
  };
}

// Calcul du volume total d'une séance
function calculateSessionVolume(sets: WorkoutSet[]): SessionVolume {
  let totalVolume = 0;
  let workingSetsVolume = 0;
  let warmupVolume = 0;

  for (const set of sets) {
    const exercise = getExercise(set.exerciseId);
    const result = calculateSetVolume(
      set.weight,
      set.reps,
      set.tags,
      exercise.isUnilateral
    );

    totalVolume += result.rawVolume;

    if (result.isExcluded) {
      warmupVolume += result.rawVolume;
    } else {
      workingSetsVolume += result.effectiveVolume;
    }
  }

  return {
    totalVolume,
    workingSetsVolume,
    warmupVolume,
    workingSetCount: sets.filter(s => !(s.tags & TAG_WARMUP)).length
  };
}
```

### 4.3 Volume par Groupe Musculaire

```typescript
interface MuscleVolume {
  muscleId: string;
  rawVolume: number;
  weightedVolume: number;
  contribution: number; // Pourcentage du total
}

function calculateMuscleVolumes(
  sets: WorkoutSet[]
): Map<string, MuscleVolume> {
  const muscleVolumes = new Map<string, MuscleVolume>();

  for (const set of sets) {
    if (set.tags & TAG_WARMUP) continue;

    const exercise = getExercise(set.exerciseId);
    const setVolume = calculateSetVolume(
      set.weight,
      set.reps,
      set.tags,
      exercise.isUnilateral
    ).effectiveVolume;

    // Répartir le volume selon le profil musculaire
    const muscleProfile = JSON.parse(exercise.muscleProfile);

    for (const [muscleId, weight] of Object.entries(muscleProfile)) {
      const weightedContribution = setVolume * (weight as number);

      if (!muscleVolumes.has(muscleId)) {
        muscleVolumes.set(muscleId, {
          muscleId,
          rawVolume: 0,
          weightedVolume: 0,
          contribution: 0
        });
      }

      const mv = muscleVolumes.get(muscleId)!;
      mv.rawVolume += setVolume;
      mv.weightedVolume += weightedContribution;
    }
  }

  // Calculer les contributions (%)
  const totalWeighted = Array.from(muscleVolumes.values())
    .reduce((sum, mv) => sum + mv.weightedVolume, 0);

  for (const mv of muscleVolumes.values()) {
    mv.contribution = (mv.weightedVolume / totalWeighted) * 100;
  }

  return muscleVolumes;
}
```

---

## 5. Heatmap Musculaire

### 5.1 Profils Musculaires Standards

```json
{
  "squat": {
    "quads": 1.0,
    "glutes": 0.7,
    "hamstrings": 0.4,
    "lower_back": 0.3,
    "abs": 0.2
  },
  "bench_press": {
    "chest": 1.0,
    "triceps": 0.6,
    "shoulders_front": 0.4
  },
  "deadlift": {
    "back_lats": 0.8,
    "lower_back": 1.0,
    "glutes": 0.8,
    "hamstrings": 0.7,
    "traps": 0.5,
    "forearms": 0.4
  },
  "barbell_row": {
    "back_lats": 1.0,
    "back_upper": 0.8,
    "biceps": 0.5,
    "shoulders_rear": 0.4
  }
}
```

### 5.2 Calcul de l'Intensité

```typescript
type IntensityLevel = 'very_low' | 'low' | 'medium' | 'high' | 'very_high';

interface MuscleHeatmapData {
  muscleId: string;
  absoluteVolume: number;
  normalizedValue: number; // 0-100
  intensity: IntensityLevel;
  color: string;
}

function generateMuscleHeatmap(
  userId: string,
  startDate: Date,
  endDate: Date
): MuscleHeatmapData[] {
  // Récupérer tous les sets de la période
  const sets = getSetsByDateRange(userId, startDate, endDate);

  // Calculer les volumes par muscle
  const muscleVolumes = calculateMuscleVolumes(sets);

  // Trouver le max pour normalisation
  const maxVolume = Math.max(
    ...Array.from(muscleVolumes.values()).map(mv => mv.weightedVolume)
  );

  // Générer les données heatmap
  const heatmapData: MuscleHeatmapData[] = [];

  for (const [muscleId, mv] of muscleVolumes) {
    const normalized = maxVolume > 0
      ? (mv.weightedVolume / maxVolume) * 100
      : 0;

    const intensity = categorizeIntensity(normalized);
    const color = getIntensityColor(intensity);

    heatmapData.push({
      muscleId,
      absoluteVolume: mv.weightedVolume,
      normalizedValue: normalized,
      intensity,
      color
    });
  }

  return heatmapData;
}

function categorizeIntensity(normalizedValue: number): IntensityLevel {
  if (normalizedValue >= 80) return 'very_high';
  if (normalizedValue >= 60) return 'high';
  if (normalizedValue >= 40) return 'medium';
  if (normalizedValue >= 20) return 'low';
  return 'very_low';
}

function getIntensityColor(intensity: IntensityLevel): string {
  const colors: Record<IntensityLevel, string> = {
    'very_high': '#FF4444', // Rouge vif
    'high':      '#FF8844', // Orange
    'medium':    '#FFCC44', // Jaune
    'low':       '#88CC44', // Vert clair
    'very_low':  '#444444'  // Gris
  };
  return colors[intensity];
}
```

### 5.3 Rendu SVG Dynamique

```typescript
function generateHeatmapSVG(heatmapData: MuscleHeatmapData[]): string {
  // Mapping muscle ID → path SVG
  const musclePathMap: Record<string, string> = {
    'chest': 'M50,80 C60,70 80,75 90,85...',
    'quads': 'M40,180 L60,180 L65,250...',
    // ... autres muscles
  };

  let svgPaths = '';

  for (const data of heatmapData) {
    const pathD = musclePathMap[data.muscleId];
    if (pathD) {
      svgPaths += `
        <path
          id="muscle-${data.muscleId}"
          d="${pathD}"
          fill="${data.color}"
          opacity="${0.3 + (data.normalizedValue / 100) * 0.7}"
          data-volume="${data.absoluteVolume}"
          data-intensity="${data.intensity}"
        />
      `;
    }
  }

  return `
    <svg viewBox="0 0 200 400" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <filter id="glow">
          <feGaussianBlur stdDeviation="2" result="coloredBlur"/>
          <feMerge>
            <feMergeNode in="coloredBlur"/>
            <feMergeNode in="SourceGraphic"/>
          </feMerge>
        </filter>
      </defs>

      <!-- Silhouette de base -->
      <path id="body-outline" d="..." fill="#1A1A1A" />

      <!-- Groupes musculaires avec couleurs dynamiques -->
      ${svgPaths}
    </svg>
  `;
}
```

---

## 6. Détection de Records

### 6.1 Types de Records

```typescript
enum RecordType {
  WEIGHT_1RM = 'weight_1rm',         // 1RM estimé le plus haut
  WEIGHT_ACTUAL = 'weight_actual',    // Poids max réellement soulevé
  VOLUME_SESSION = 'volume_session',  // Volume max sur une séance
  VOLUME_SET = 'volume_set',          // Volume max sur une série
  REPS_AT_WEIGHT = 'reps_at_weight'   // Max reps à un poids donné
}

interface PersonalRecord {
  id: string;
  userId: string;
  exerciseId: string;
  recordType: RecordType;
  value: number;
  secondaryValue?: number;  // Ex: le poids pour REPS_AT_WEIGHT
  setId: string;
  workoutId: string;
  achievedAt: number;
  previousValue?: number;
  improvementPct?: number;
}
```

### 6.2 Algorithme de Détection

```typescript
interface PRCheckResult {
  isPR: boolean;
  recordType?: RecordType;
  previousRecord?: PersonalRecord;
  improvement?: number;
  improvementPct?: number;
}

function checkForPR(
  set: WorkoutSet,
  exercise: Exercise
): PRCheckResult[] {
  const results: PRCheckResult[] = [];

  // Ignorer les warmups
  if (set.tags & TAG_WARMUP) {
    return results;
  }

  // 1. Vérifier le poids max (WEIGHT_ACTUAL)
  const weightRecord = getRecord(
    set.userId,
    set.exerciseId,
    RecordType.WEIGHT_ACTUAL
  );

  if (!weightRecord || set.weight > weightRecord.value) {
    results.push({
      isPR: true,
      recordType: RecordType.WEIGHT_ACTUAL,
      previousRecord: weightRecord,
      improvement: weightRecord ? set.weight - weightRecord.value : set.weight,
      improvementPct: weightRecord
        ? ((set.weight - weightRecord.value) / weightRecord.value) * 100
        : 100
    });
  }

  // 2. Vérifier le 1RM estimé (WEIGHT_1RM)
  const estimated1RM = calculateOneRM(set.weight, set.reps, set.rpe).value;
  const oneRMRecord = getRecord(
    set.userId,
    set.exerciseId,
    RecordType.WEIGHT_1RM
  );

  if (!oneRMRecord || estimated1RM > oneRMRecord.value) {
    results.push({
      isPR: true,
      recordType: RecordType.WEIGHT_1RM,
      previousRecord: oneRMRecord,
      improvement: oneRMRecord ? estimated1RM - oneRMRecord.value : estimated1RM,
      improvementPct: oneRMRecord
        ? ((estimated1RM - oneRMRecord.value) / oneRMRecord.value) * 100
        : 100
    });
  }

  // 3. Vérifier le volume de la série (VOLUME_SET)
  const setVolume = calculateSetVolume(
    set.weight,
    set.reps,
    set.tags,
    exercise.isUnilateral
  ).effectiveVolume;

  const volumeRecord = getRecord(
    set.userId,
    set.exerciseId,
    RecordType.VOLUME_SET
  );

  if (!volumeRecord || setVolume > volumeRecord.value) {
    results.push({
      isPR: true,
      recordType: RecordType.VOLUME_SET,
      previousRecord: volumeRecord,
      improvement: volumeRecord ? setVolume - volumeRecord.value : setVolume,
      improvementPct: volumeRecord
        ? ((setVolume - volumeRecord.value) / volumeRecord.value) * 100
        : 100
    });
  }

  // 4. Vérifier les reps à ce poids (REPS_AT_WEIGHT)
  const repsRecord = getRecord(
    set.userId,
    set.exerciseId,
    RecordType.REPS_AT_WEIGHT,
    { weight: set.weight }
  );

  if (!repsRecord || set.reps > repsRecord.value) {
    results.push({
      isPR: true,
      recordType: RecordType.REPS_AT_WEIGHT,
      previousRecord: repsRecord,
      improvement: repsRecord ? set.reps - repsRecord.value : set.reps,
      improvementPct: repsRecord
        ? ((set.reps - repsRecord.value) / repsRecord.value) * 100
        : 100
    });
  }

  return results;
}
```

### 6.3 Mise à Jour des Records

```typescript
async function updateRecordsForSet(
  set: WorkoutSet,
  prResults: PRCheckResult[]
): Promise<void> {
  const transaction = db.transaction();

  try {
    for (const pr of prResults) {
      if (!pr.isPR) continue;

      const newRecord: PersonalRecord = {
        id: generateUUID(),
        userId: set.userId,
        exerciseId: set.exerciseId,
        recordType: pr.recordType!,
        value: getRecordValue(set, pr.recordType!),
        secondaryValue: pr.recordType === RecordType.REPS_AT_WEIGHT
          ? set.weight
          : undefined,
        setId: set.id,
        workoutId: set.workoutId,
        achievedAt: set.performedAt,
        previousValue: pr.previousRecord?.value,
        improvementPct: pr.improvementPct
      };

      // Upsert le record
      await transaction.upsert('personal_records', newRecord, {
        conflictKeys: ['userId', 'exerciseId', 'recordType']
      });

      // Mettre à jour le tag PR sur la série
      await transaction.update('sets', set.id, {
        tags: set.tags | TAG_PR
      });
    }

    await transaction.commit();

    // Déclencher les notifications/animations
    for (const pr of prResults.filter(p => p.isPR)) {
      emitPRNotification(set, pr);
    }
  } catch (error) {
    await transaction.rollback();
    throw error;
  }
}
```

---

## 7. Pré-remplissage Intelligent

### 7.1 Algorithme de Sélection

```typescript
interface PrefillSource {
  type: 'last_session' | 'template' | 'exercise_default' | 'smart_suggestion';
  confidence: number; // 0-1
  data: {
    weight: number;
    reps: number;
    rpe?: number;
  };
  metadata?: {
    daysSinceLastPerformed?: number;
    previousSuccessRate?: number;
  };
}

async function getPrefillData(
  userId: string,
  exerciseId: string,
  workoutId: string,
  setNumber: number
): Promise<PrefillSource> {
  // 1. Chercher dans la séance actuelle (sets précédents du même exercice)
  const currentWorkoutSets = await getWorkoutSets(workoutId, exerciseId);
  if (currentWorkoutSets.length > 0) {
    const lastSet = currentWorkoutSets[currentWorkoutSets.length - 1];
    return {
      type: 'last_session',
      confidence: 0.95,
      data: {
        weight: lastSet.weight,
        reps: lastSet.reps,
        rpe: lastSet.rpe
      }
    };
  }

  // 2. Chercher la dernière séance avec cet exercice
  const lastPerformance = await getLastPerformance(userId, exerciseId);
  if (lastPerformance) {
    const daysSince = daysBetween(lastPerformance.performedAt, Date.now());

    // Ajuster la confiance selon la fraîcheur
    const freshness = Math.max(0, 1 - daysSince / 30); // Décline sur 30 jours

    return {
      type: 'last_session',
      confidence: 0.8 * freshness,
      data: {
        weight: lastPerformance.weight,
        reps: lastPerformance.reps,
        rpe: lastPerformance.rpe
      },
      metadata: {
        daysSinceLastPerformed: daysSince
      }
    };
  }

  // 3. Chercher dans le template de séance
  const template = await getWorkoutTemplate(workoutId);
  if (template) {
    const templateExercise = template.exercises.find(e => e.exerciseId === exerciseId);
    if (templateExercise?.targetWeight) {
      return {
        type: 'template',
        confidence: 0.6,
        data: {
          weight: templateExercise.targetWeight,
          reps: parseInt(templateExercise.targetReps.split('-')[0]) || 10
        }
      };
    }
  }

  // 4. Valeurs par défaut de l'exercice
  const exercise = await getExercise(exerciseId);
  return {
    type: 'exercise_default',
    confidence: 0.3,
    data: {
      weight: exercise.isBodyweight ? 0 : 20,
      reps: 10
    }
  };
}
```

### 7.2 Suggestion Intelligente avec ML (Optionnel)

```typescript
// Modèle simplifié de prédiction basé sur la progression historique
interface ProgressionModel {
  exerciseId: string;
  avgWeeklyIncrease: number;  // Augmentation moyenne par semaine
  plateauThreshold: number;    // Nombre de séances sans progression
  currentStreak: number;       // Séances consécutives avec progression
}

async function getSmartSuggestion(
  userId: string,
  exerciseId: string
): Promise<PrefillSource | null> {
  const history = await getExerciseHistory(userId, exerciseId, limit: 20);

  if (history.length < 5) {
    return null; // Pas assez de données
  }

  // Analyser la tendance de progression
  const progressionModel = analyzeProgression(history);

  if (progressionModel.currentStreak >= 3) {
    // Utilisateur en progression constante → suggérer une augmentation
    const lastWeight = history[0].maxWeight;
    const suggestedIncrease = Math.min(
      progressionModel.avgWeeklyIncrease,
      lastWeight * 0.05 // Max 5%
    );

    return {
      type: 'smart_suggestion',
      confidence: 0.7,
      data: {
        weight: roundToIncrement(lastWeight + suggestedIncrease, 2.5),
        reps: history[0].avgReps
      },
      metadata: {
        previousSuccessRate: progressionModel.currentStreak / history.length
      }
    };
  }

  return null;
}

function analyzeProgression(history: ExerciseSession[]): ProgressionModel {
  let increases = 0;
  let totalIncrease = 0;
  let currentStreak = 0;
  let foundDecrease = false;

  for (let i = 0; i < history.length - 1; i++) {
    const current = history[i].maxWeight;
    const previous = history[i + 1].maxWeight;

    if (current > previous) {
      increases++;
      totalIncrease += current - previous;

      if (!foundDecrease) {
        currentStreak++;
      }
    } else if (current < previous) {
      foundDecrease = true;
    }
  }

  return {
    exerciseId: history[0].exerciseId,
    avgWeeklyIncrease: increases > 0 ? totalIncrease / increases : 0,
    plateauThreshold: 4,
    currentStreak
  };
}
```

---

## 8. Résolution de Conflits Sync

### 8.1 Stratégies de Résolution

```
┌─────────────────────────────────────────────────────────────────┐
│                MATRICE DE RÉSOLUTION DE CONFLITS                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Type de Conflit           │ Stratégie        │ Priorité        │
│  ──────────────────────────┼──────────────────┼────────────────│
│  Même série modifiée       │ LWW (timestamp)  │ Plus récent    │
│  Série créée 2 devices     │ Merge (garder 2) │ Les deux       │
│  Workout supprimé + série  │ Restore + merge  │ Données        │
│  Stats recalculées         │ Server authority │ Serveur        │
│  Paramètres utilisateur    │ LWW (timestamp)  │ Plus récent    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 8.2 Implémentation Last-Write-Wins

```typescript
interface SyncEntity {
  id: string;
  updatedAt: number;
  deviceId: string;
  version: number;
}

interface ConflictResult {
  winner: 'client' | 'server';
  resolution: 'lww' | 'merge' | 'server_authority';
  mergedData?: any;
}

function resolveConflict(
  clientEntity: SyncEntity,
  serverEntity: SyncEntity,
  entityType: string
): ConflictResult {
  // 1. Vérifier si c'est le même device (pas de vrai conflit)
  if (clientEntity.deviceId === serverEntity.deviceId) {
    // Simple LWW
    return {
      winner: clientEntity.updatedAt > serverEntity.updatedAt ? 'client' : 'server',
      resolution: 'lww'
    };
  }

  // 2. Entités avec autorité serveur
  const serverAuthorityTypes = ['personal_records', 'analytics_cache'];
  if (serverAuthorityTypes.includes(entityType)) {
    return {
      winner: 'server',
      resolution: 'server_authority'
    };
  }

  // 3. Entités mergeable (sets créés sur différents devices)
  if (entityType === 'set' && isNewEntity(clientEntity, serverEntity)) {
    return {
      winner: 'client', // Les deux sont gardés
      resolution: 'merge',
      mergedData: {
        keepBoth: true,
        clientId: clientEntity.id,
        serverId: serverEntity.id
      }
    };
  }

  // 4. LWW standard
  const clientTime = clientEntity.updatedAt;
  const serverTime = serverEntity.updatedAt;

  // Tolérance de 1 seconde pour timestamps quasi-identiques
  if (Math.abs(clientTime - serverTime) < 1000) {
    // En cas d'égalité, le serveur gagne (source de vérité)
    return {
      winner: 'server',
      resolution: 'lww'
    };
  }

  return {
    winner: clientTime > serverTime ? 'client' : 'server',
    resolution: 'lww'
  };
}

function isNewEntity(client: SyncEntity, server: SyncEntity): boolean {
  // Détecte si c'est une création simultanée sur 2 devices
  // (IDs différents mais créés dans une fenêtre proche)
  return client.id !== server.id &&
         Math.abs(client.updatedAt - server.updatedAt) < 60000; // 1 minute
}
```

### 8.3 Processus de Sync Complet

```typescript
interface SyncResult {
  processed: string[];
  conflicts: ConflictReport[];
  serverChanges: SyncEntity[];
}

async function processSyncBatch(
  clientChanges: SyncChange[],
  lastSyncTimestamp: number
): Promise<SyncResult> {
  const result: SyncResult = {
    processed: [],
    conflicts: [],
    serverChanges: []
  };

  // 1. Récupérer les changements serveur depuis le dernier sync
  const serverChanges = await getServerChangesSince(lastSyncTimestamp);

  // 2. Détecter les conflits
  const conflictingIds = new Set<string>();
  for (const clientChange of clientChanges) {
    const serverVersion = serverChanges.find(
      s => s.entityId === clientChange.entityId
    );

    if (serverVersion) {
      conflictingIds.add(clientChange.entityId);
    }
  }

  // 3. Traiter les changements sans conflit
  for (const change of clientChanges) {
    if (!conflictingIds.has(change.entityId)) {
      await applyClientChange(change);
      result.processed.push(change.entityId);
    }
  }

  // 4. Résoudre les conflits
  for (const entityId of conflictingIds) {
    const clientChange = clientChanges.find(c => c.entityId === entityId)!;
    const serverChange = serverChanges.find(s => s.entityId === entityId)!;

    const resolution = resolveConflict(
      clientChange.data,
      serverChange.data,
      clientChange.entityType
    );

    if (resolution.winner === 'client') {
      await applyClientChange(clientChange);
      result.processed.push(entityId);
    }

    result.conflicts.push({
      entityId,
      entityType: clientChange.entityType,
      resolution: resolution.resolution,
      winner: resolution.winner
    });
  }

  // 5. Retourner les changements serveur à appliquer côté client
  result.serverChanges = serverChanges.filter(
    s => !conflictingIds.has(s.entityId) ||
         result.conflicts.find(c => c.entityId === s.entityId)?.winner === 'server'
  );

  return result;
}
```

---

## Annexes

### A. Constantes et Seuils

```typescript
const ALGORITHM_CONSTANTS = {
  // 1RM
  EPLEY_FACTOR: 30,
  BRZYCKI_NUMERATOR: 36,
  BRZYCKI_DENOMINATOR: 37,
  RPE_ADJUSTMENT_FACTOR: 0.04,

  // Progression
  DEFAULT_PROGRESSIVE_RATE: 0.025,  // 2.5%
  MAX_SINGLE_SESSION_INCREASE: 0.10, // 10%
  WEIGHT_INCREMENT_KG: 2.5,
  WEIGHT_INCREMENT_LB: 5,

  // Heatmap
  INTENSITY_THRESHOLD_VERY_HIGH: 0.8,
  INTENSITY_THRESHOLD_HIGH: 0.6,
  INTENSITY_THRESHOLD_MEDIUM: 0.4,
  INTENSITY_THRESHOLD_LOW: 0.2,

  // Sync
  SYNC_CONFLICT_TIME_TOLERANCE_MS: 1000,
  NEW_ENTITY_TIME_WINDOW_MS: 60000,

  // Tags (Bitmask)
  TAG_WARMUP: 0b00000001,
  TAG_FAILURE: 0b00000010,
  TAG_DROP_SET: 0b00000100,
  TAG_MYO_REPS: 0b00001000,
  TAG_PR: 0b00010000,
  TAG_ASSISTED: 0b00100000,
  TAG_PAUSED: 0b01000000
};
```

### B. Références Scientifiques

1. **Epley, B.** (1985). *Poundage Chart*. Boyd Epley Workout.
2. **Brzycki, M.** (1993). *Strength Testing—Predicting a One-Rep Max from Reps-to-Fatigue*. Journal of Physical Education, Recreation & Dance, 64(1), 88-90.
3. **Zourdos, M. C., et al.** (2016). *Novel Resistance Training-Specific Rating of Perceived Exertion Scale Measuring Repetitions in Reserve*. Journal of Strength and Conditioning Research, 30(1), 267-275.
4. **Schoenfeld, B. J.** (2010). *The Mechanisms of Muscle Hypertrophy and Their Application to Resistance Training*. Journal of Strength and Conditioning Research, 24(10), 2857-2872.

---

*Document Algorithmes v1.0 - Application Musculation High-Performance*
