import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iron_log/core/database/database.dart';
import 'package:iron_log/core/constants/app_constants.dart';
import 'package:iron_log/core/utils/calculations.dart';
import 'package:iron_log/core/utils/live_activity_manager.dart';

/// Current active workout state
class ActiveSessionState {
  final Workout? workout;
  final List<Set> sets;
  final List<Exercise> exercises;
  final Map<String, List<Set>> setsByExercise;
  final int currentExerciseIndex;
  final bool isLoading;
  final String? error;

  const ActiveSessionState({
    this.workout,
    this.sets = const [],
    this.exercises = const [],
    this.setsByExercise = const {},
    this.currentExerciseIndex = 0,
    this.isLoading = false,
    this.error,
  });

  bool get hasActiveWorkout => workout != null && workout!.status == 'active';

  double get totalVolume {
    double total = 0;
    for (final set in sets) {
      if (!SetTags.hasTag(set.tags, SetTags.warmup)) {
        total += set.weight * set.reps;
      }
    }
    return total;
  }

  int get workingSetCount {
    return sets.where((s) => !SetTags.hasTag(s.tags, SetTags.warmup)).length;
  }

  Duration get elapsedTime {
    if (workout == null) return Duration.zero;
    final start = DateTime.fromMillisecondsSinceEpoch(workout!.startedAt * 1000);
    return DateTime.now().difference(start);
  }

  ActiveSessionState copyWith({
    Workout? workout,
    List<Set>? sets,
    List<Exercise>? exercises,
    Map<String, List<Set>>? setsByExercise,
    int? currentExerciseIndex,
    bool? isLoading,
    String? error,
  }) {
    return ActiveSessionState(
      workout: workout ?? this.workout,
      sets: sets ?? this.sets,
      exercises: exercises ?? this.exercises,
      setsByExercise: setsByExercise ?? this.setsByExercise,
      currentExerciseIndex: currentExerciseIndex ?? this.currentExerciseIndex,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Provider for active session
final activeSessionProvider =
    StateNotifierProvider<ActiveSessionNotifier, ActiveSessionState>((ref) {
  final db = ref.watch(databaseProvider);
  return ActiveSessionNotifier(db);
});

class ActiveSessionNotifier extends StateNotifier<ActiveSessionState> {
  final AppDatabase _db;
  StreamSubscription? _setsSubscription;

  ActiveSessionNotifier(this._db) : super(const ActiveSessionState()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    try {
      // Check for existing active workout (crash recovery)
      final activeWorkout = await _db.getActiveWorkout();
      final exercises = await _db.getAllExercises();

      if (activeWorkout != null) {
        // Resume session
        await _loadWorkoutData(activeWorkout, exercises);
      } else {
        state = state.copyWith(
          exercises: exercises,
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> _loadWorkoutData(Workout workout, List<Exercise> exercises) async {
    // Watch sets for this workout
    _setsSubscription?.cancel();
    _setsSubscription = _db.watchSetsForWorkout(workout.id).listen((sets) {
      final setsByExercise = <String, List<Set>>{};
      for (final set in sets) {
        setsByExercise.putIfAbsent(set.exerciseId, () => []).add(set);
      }

      state = state.copyWith(
        workout: workout,
        sets: sets,
        exercises: exercises,
        setsByExercise: setsByExercise,
        isLoading: false,
      );
    });
  }

  /// Start a new workout
  Future<void> startWorkout({String? name, double? bodyweight}) async {
    state = state.copyWith(isLoading: true);
    try {
      final workoutId = await _db.createWorkout(
        name: name,
        bodyweight: bodyweight,
      );
      final workout = await _db.getActiveWorkout();
      if (workout != null) {
        await _loadWorkoutData(workout, state.exercises);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  /// Add a set to the current workout
  Future<void> addSet({
    required String exerciseId,
    required double weight,
    required int reps,
    double? rpe,
    int tags = 0,
  }) async {
    if (!state.hasActiveWorkout) return;

    final existingSets = state.setsByExercise[exerciseId] ?? [];
    final setNumber = existingSets.length + 1;

    await _db.addSet(
      workoutId: state.workout!.id,
      exerciseId: exerciseId,
      setNumber: setNumber,
      weight: weight,
      reps: reps,
      rpe: rpe,
      tags: tags,
    );
  }

  /// Delete a set
  Future<void> deleteSet(String setId) async {
    await _db.deleteSet(setId);
  }

  /// Update an existing set
  Future<void> updateSet(String setId, {double? weight, int? reps, double? rpe, int? tags}) async {
    await _db.updateSet(setId, weight: weight, reps: reps, rpe: rpe, tags: tags);
  }

  /// Get suggested values for an exercise
  Future<SetSuggestion> getSuggestion(String exerciseId) async {
    final lastSet = await _db.getLastSetForExercise(exerciseId);
    final exercise = state.exercises.firstWhere((e) => e.id == exerciseId);

    if (lastSet != null) {
      // Apply progressive overload
      final suggestedWeight = Calculations.suggestProgressiveWeight(
        lastSet.weight,
        progressRate: ProgressionDefaults.rate,
      );

      return SetSuggestion(
        weight: suggestedWeight,
        reps: lastSet.reps,
        rpe: lastSet.rpe,
        source: 'last_session',
        isProgressive: suggestedWeight > lastSet.weight,
      );
    }

    // Default values
    return SetSuggestion(
      weight: 20,
      reps: 10,
      source: 'default',
      isProgressive: false,
    );
  }

  /// Set current exercise index
  void setCurrentExerciseIndex(int index) {
    state = state.copyWith(currentExerciseIndex: index);
    _db.updateSessionState(exerciseIdx: index);
  }

  /// Finish the current workout
  Future<void> finishWorkout() async {
    if (!state.hasActiveWorkout) return;
    await _db.finishWorkout(state.workout!.id);
    _setsSubscription?.cancel();
    state = const ActiveSessionState();
    await _init();
  }

  /// Abandon the current workout
  Future<void> abandonWorkout() async {
    if (!state.hasActiveWorkout) return;
    await _db.abandonWorkout(state.workout!.id);
    _setsSubscription?.cancel();
    state = const ActiveSessionState();
    await _init();
  }

  @override
  void dispose() {
    _setsSubscription?.cancel();
    super.dispose();
  }
}

/// Set suggestion from pre-fill logic
class SetSuggestion {
  final double weight;
  final int reps;
  final double? rpe;
  final String source;
  final bool isProgressive;

  const SetSuggestion({
    required this.weight,
    required this.reps,
    this.rpe,
    required this.source,
    required this.isProgressive,
  });
}

/// Provider for rest timer
final restTimerProvider = StateNotifierProvider<RestTimerNotifier, RestTimerState>((ref) {
  return RestTimerNotifier();
});

class RestTimerState {
  final bool isRunning;
  final int totalSeconds;
  final int remainingSeconds;
  final String? exerciseName;
  final int? setNumber;

  const RestTimerState({
    this.isRunning = false,
    this.totalSeconds = 0,
    this.remainingSeconds = 0,
    this.exerciseName,
    this.setNumber,
  });

  double get progress {
    if (totalSeconds == 0) return 0;
    return 1 - (remainingSeconds / totalSeconds);
  }

  RestTimerState copyWith({
    bool? isRunning,
    int? totalSeconds,
    int? remainingSeconds,
    String? exerciseName,
    int? setNumber,
  }) {
    return RestTimerState(
      isRunning: isRunning ?? this.isRunning,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      exerciseName: exerciseName ?? this.exerciseName,
      setNumber: setNumber ?? this.setNumber,
    );
  }
}

class RestTimerNotifier extends StateNotifier<RestTimerState> {
  Timer? _timer;
  Function()? onComplete;

  RestTimerNotifier() : super(const RestTimerState()) {
    // Initialize Live Activities on iOS
    if (Platform.isIOS) {
      liveActivityManager.init();
    }
  }

  /// Start timer with Live Activity support
  void start(
    int seconds, {
    Function()? onComplete,
    String? exerciseName,
    int? setNumber,
  }) {
    _timer?.cancel();
    this.onComplete = onComplete;

    state = RestTimerState(
      isRunning: true,
      totalSeconds: seconds,
      remainingSeconds: seconds,
      exerciseName: exerciseName,
      setNumber: setNumber,
    );

    // Start Live Activity on iOS
    _startLiveActivity();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.remainingSeconds <= 1) {
        stop();
        this.onComplete?.call();
      } else {
        final newRemaining = state.remainingSeconds - 1;
        state = state.copyWith(remainingSeconds: newRemaining);

        // Update Live Activity every second
        _updateLiveActivity(newRemaining);
      }
    });
  }

  void addTime(int seconds) {
    if (!state.isRunning) return;
    state = state.copyWith(
      totalSeconds: state.totalSeconds + seconds,
      remainingSeconds: state.remainingSeconds + seconds,
    );

    // Update Live Activity with new time
    _updateLiveActivity(state.remainingSeconds);
  }

  void stop() {
    _timer?.cancel();
    _endLiveActivity();
    state = const RestTimerState();
  }

  void skip() {
    _timer?.cancel();
    _endLiveActivity();
    state = const RestTimerState();
  }

  // ==================== LIVE ACTIVITY HELPERS ====================

  Future<void> _startLiveActivity() async {
    if (!Platform.isIOS) return;

    await liveActivityManager.startRestTimer(
      totalSeconds: state.totalSeconds,
      remainingSeconds: state.remainingSeconds,
      exerciseName: state.exerciseName ?? 'Repos',
      setNumber: state.setNumber ?? 1,
    );
  }

  Future<void> _updateLiveActivity(int remainingSeconds) async {
    if (!Platform.isIOS) return;

    await liveActivityManager.updateRestTimer(
      remainingSeconds: remainingSeconds,
      totalSeconds: state.totalSeconds,
    );
  }

  Future<void> _endLiveActivity() async {
    if (!Platform.isIOS) return;
    await liveActivityManager.endActivity();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _endLiveActivity();
    super.dispose();
  }
}

/// Provider for exercise list
final exercisesProvider = FutureProvider<List<Exercise>>((ref) async {
  final db = ref.watch(databaseProvider);
  return db.getAllExercises();
});

/// Provider for recent workouts
final recentWorkoutsProvider = FutureProvider<List<Workout>>((ref) async {
  final db = ref.watch(databaseProvider);
  return db.getRecentWorkouts(limit: 20);
});
