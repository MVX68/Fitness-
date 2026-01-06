/// Set Tags (Bitmask values)
class SetTags {
  static const int warmup = 1;      // 0b00000001
  static const int failure = 2;     // 0b00000010
  static const int dropSet = 4;     // 0b00000100
  static const int myoReps = 8;     // 0b00001000
  static const int pr = 16;         // 0b00010000
  static const int assisted = 32;   // 0b00100000
  static const int paused = 64;     // 0b01000000

  static bool hasTag(int tags, int tag) => (tags & tag) != 0;
  static int addTag(int tags, int tag) => tags | tag;
  static int removeTag(int tags, int tag) => tags & ~tag;
  static int toggleTag(int tags, int tag) => tags ^ tag;
}

/// Rest time presets in seconds
class RestPresets {
  static const int compoundHeavy = 180;   // Squat, Deadlift
  static const int compoundMedium = 120;  // Rows, Press
  static const int isolation = 60;        // Curls, Extensions
  static const int defaultRest = 90;
}

/// Weight increments
class WeightIncrements {
  static const double kg = 2.5;
  static const double lb = 5.0;
}

/// 1RM calculation constants
class OneRMConstants {
  static const double epleyFactor = 30.0;
  static const double brzyckiNumerator = 36.0;
  static const double brzyckiDenominator = 37.0;
  static const double rpeAdjustmentFactor = 0.04;
}

/// Progressive overload default rate
class ProgressionDefaults {
  static const double rate = 0.025; // 2.5%
  static const double maxSingleSessionIncrease = 0.10; // 10%
}

/// Workout status values
class WorkoutStatus {
  static const String active = 'active';
  static const String paused = 'paused';
  static const String finished = 'finished';
  static const String abandoned = 'abandoned';
}

/// Exercise categories
class ExerciseCategory {
  static const String compound = 'compound';
  static const String isolation = 'isolation';
  static const String cardio = 'cardio';
  static const String mobility = 'mobility';
}

/// Movement types
class MovementType {
  static const String push = 'push';
  static const String pull = 'pull';
  static const String legs = 'legs';
  static const String core = 'core';
  static const String other = 'other';
}
