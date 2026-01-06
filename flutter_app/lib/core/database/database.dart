import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/exercises.dart';
import 'tables/workouts.dart';
import 'tables/sets.dart';

part 'database.g.dart';

/// Provider for the database instance
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Database must be initialized in main.dart');
});

@DriftDatabase(tables: [
  Exercises,
  Equipment,
  MuscleGroups,
  Workouts,
  WorkoutExercises,
  Sets,
  PersonalRecords,
  SessionState,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedData();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Handle future migrations here
      },
    );
  }

  /// Seed initial data
  Future<void> _seedData() async {
    // Insert equipment
    await batch((batch) {
      batch.insertAll(equipment, [
        EquipmentCompanion.insert(id: 'barbell', name: 'Barre Olympique', icon: const Value('barbell'), defaultWeight: const Value(20.0)),
        EquipmentCompanion.insert(id: 'ez_bar', name: 'Barre EZ', icon: const Value('ez_bar'), defaultWeight: const Value(10.0)),
        EquipmentCompanion.insert(id: 'dumbbell', name: 'Haltères', icon: const Value('dumbbell'), defaultWeight: const Value(0.0)),
        EquipmentCompanion.insert(id: 'cable', name: 'Poulie/Cable', icon: const Value('cable'), defaultWeight: const Value(0.0)),
        EquipmentCompanion.insert(id: 'machine', name: 'Machine', icon: const Value('machine'), defaultWeight: const Value(0.0)),
        EquipmentCompanion.insert(id: 'bodyweight', name: 'Poids du Corps', icon: const Value('body'), defaultWeight: const Value(0.0)),
        EquipmentCompanion.insert(id: 'kettlebell', name: 'Kettlebell', icon: const Value('kettlebell'), defaultWeight: const Value(0.0)),
      ]);
    });

    // Insert muscle groups
    await batch((batch) {
      batch.insertAll(muscleGroups, [
        MuscleGroupsCompanion.insert(id: 'chest', name: 'Chest', displayName: 'Pectoraux', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'back_lats', name: 'Lats', displayName: 'Dorsaux', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'shoulders_front', name: 'Front Delts', displayName: 'Épaules Avant', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'shoulders_side', name: 'Side Delts', displayName: 'Épaules Latérales', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'biceps', name: 'Biceps', displayName: 'Biceps', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'triceps', name: 'Triceps', displayName: 'Triceps', bodyRegion: 'upper'),
        MuscleGroupsCompanion.insert(id: 'quads', name: 'Quadriceps', displayName: 'Quadriceps', bodyRegion: 'lower'),
        MuscleGroupsCompanion.insert(id: 'hamstrings', name: 'Hamstrings', displayName: 'Ischio-jambiers', bodyRegion: 'lower'),
        MuscleGroupsCompanion.insert(id: 'glutes', name: 'Glutes', displayName: 'Fessiers', bodyRegion: 'lower'),
        MuscleGroupsCompanion.insert(id: 'calves', name: 'Calves', displayName: 'Mollets', bodyRegion: 'lower'),
        MuscleGroupsCompanion.insert(id: 'abs', name: 'Abs', displayName: 'Abdominaux', bodyRegion: 'core'),
        MuscleGroupsCompanion.insert(id: 'lower_back', name: 'Lower Back', displayName: 'Lombaires', bodyRegion: 'core'),
      ]);
    });

    // Insert default exercises
    await batch((batch) {
      batch.insertAll(exercises, [
        // Chest
        ExercisesCompanion.insert(id: 'bench_press', name: 'Développé Couché', nameEn: const Value('Bench Press'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('push'), muscleProfile: const Value('{"chest": 1.0, "triceps": 0.6, "shoulders_front": 0.4}'), defaultRest: const Value(180)),
        ExercisesCompanion.insert(id: 'incline_bench', name: 'Développé Incliné', nameEn: const Value('Incline Bench'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('push'), muscleProfile: const Value('{"chest": 0.9, "shoulders_front": 0.6, "triceps": 0.5}'), defaultRest: const Value(180)),
        ExercisesCompanion.insert(id: 'dumbbell_press', name: 'Développé Haltères', nameEn: const Value('Dumbbell Press'), equipmentId: const Value('dumbbell'), category: const Value('compound'), movementType: const Value('push'), muscleProfile: const Value('{"chest": 1.0, "triceps": 0.5, "shoulders_front": 0.4}'), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'dips', name: 'Dips', nameEn: const Value('Dips'), equipmentId: const Value('bodyweight'), category: const Value('compound'), movementType: const Value('push'), muscleProfile: const Value('{"chest": 0.8, "triceps": 0.8, "shoulders_front": 0.4}'), isBodyweight: const Value(true), defaultRest: const Value(120)),

        // Back
        ExercisesCompanion.insert(id: 'deadlift', name: 'Soulevé de Terre', nameEn: const Value('Deadlift'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('pull'), muscleProfile: const Value('{"back_lats": 0.8, "lower_back": 1.0, "glutes": 0.8, "hamstrings": 0.7}'), defaultRest: const Value(180)),
        ExercisesCompanion.insert(id: 'barbell_row', name: 'Rowing Barre', nameEn: const Value('Barbell Row'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('pull'), muscleProfile: const Value('{"back_lats": 1.0, "biceps": 0.5}'), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'pullup', name: 'Tractions', nameEn: const Value('Pull-ups'), equipmentId: const Value('bodyweight'), category: const Value('compound'), movementType: const Value('pull'), muscleProfile: const Value('{"back_lats": 1.0, "biceps": 0.6}'), isBodyweight: const Value(true), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'lat_pulldown', name: 'Tirage Vertical', nameEn: const Value('Lat Pulldown'), equipmentId: const Value('cable'), category: const Value('compound'), movementType: const Value('pull'), muscleProfile: const Value('{"back_lats": 1.0, "biceps": 0.5}'), defaultRest: const Value(90)),
        ExercisesCompanion.insert(id: 'dumbbell_row', name: 'Rowing Haltère', nameEn: const Value('Dumbbell Row'), equipmentId: const Value('dumbbell'), category: const Value('compound'), movementType: const Value('pull'), muscleProfile: const Value('{"back_lats": 1.0, "biceps": 0.5}'), isUnilateral: const Value(true), defaultRest: const Value(90)),

        // Shoulders
        ExercisesCompanion.insert(id: 'overhead_press', name: 'Développé Militaire', nameEn: const Value('Overhead Press'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('push'), muscleProfile: const Value('{"shoulders_front": 1.0, "shoulders_side": 0.5, "triceps": 0.6}'), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'lateral_raise', name: 'Élévations Latérales', nameEn: const Value('Lateral Raise'), equipmentId: const Value('dumbbell'), category: const Value('isolation'), movementType: const Value('push'), muscleProfile: const Value('{"shoulders_side": 1.0}'), isUnilateral: const Value(true), defaultRest: const Value(60)),

        // Arms
        ExercisesCompanion.insert(id: 'barbell_curl', name: 'Curl Barre', nameEn: const Value('Barbell Curl'), equipmentId: const Value('barbell'), category: const Value('isolation'), movementType: const Value('pull'), muscleProfile: const Value('{"biceps": 1.0}'), defaultRest: const Value(60)),
        ExercisesCompanion.insert(id: 'dumbbell_curl', name: 'Curl Haltères', nameEn: const Value('Dumbbell Curl'), equipmentId: const Value('dumbbell'), category: const Value('isolation'), movementType: const Value('pull'), muscleProfile: const Value('{"biceps": 1.0}'), isUnilateral: const Value(true), defaultRest: const Value(60)),
        ExercisesCompanion.insert(id: 'tricep_pushdown', name: 'Extension Triceps Poulie', nameEn: const Value('Tricep Pushdown'), equipmentId: const Value('cable'), category: const Value('isolation'), movementType: const Value('push'), muscleProfile: const Value('{"triceps": 1.0}'), defaultRest: const Value(60)),

        // Legs
        ExercisesCompanion.insert(id: 'squat', name: 'Squat', nameEn: const Value('Squat'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('legs'), muscleProfile: const Value('{"quads": 1.0, "glutes": 0.7, "hamstrings": 0.4}'), defaultRest: const Value(180)),
        ExercisesCompanion.insert(id: 'leg_press', name: 'Presse à Cuisses', nameEn: const Value('Leg Press'), equipmentId: const Value('machine'), category: const Value('compound'), movementType: const Value('legs'), muscleProfile: const Value('{"quads": 1.0, "glutes": 0.6}'), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'romanian_deadlift', name: 'Soulevé Jambes Tendues', nameEn: const Value('Romanian Deadlift'), equipmentId: const Value('barbell'), category: const Value('compound'), movementType: const Value('legs'), muscleProfile: const Value('{"hamstrings": 1.0, "glutes": 0.8, "lower_back": 0.5}'), defaultRest: const Value(120)),
        ExercisesCompanion.insert(id: 'leg_curl', name: 'Leg Curl', nameEn: const Value('Leg Curl'), equipmentId: const Value('machine'), category: const Value('isolation'), movementType: const Value('legs'), muscleProfile: const Value('{"hamstrings": 1.0}'), defaultRest: const Value(60)),
        ExercisesCompanion.insert(id: 'leg_extension', name: 'Leg Extension', nameEn: const Value('Leg Extension'), equipmentId: const Value('machine'), category: const Value('isolation'), movementType: const Value('legs'), muscleProfile: const Value('{"quads": 1.0}'), defaultRest: const Value(60)),
        ExercisesCompanion.insert(id: 'lunges', name: 'Fentes', nameEn: const Value('Lunges'), equipmentId: const Value('dumbbell'), category: const Value('compound'), movementType: const Value('legs'), muscleProfile: const Value('{"quads": 0.9, "glutes": 0.8, "hamstrings": 0.4}'), isUnilateral: const Value(true), defaultRest: const Value(90)),
        ExercisesCompanion.insert(id: 'calf_raise', name: 'Mollets', nameEn: const Value('Calf Raise'), equipmentId: const Value('machine'), category: const Value('isolation'), movementType: const Value('legs'), muscleProfile: const Value('{"calves": 1.0}'), defaultRest: const Value(60)),

        // Core
        ExercisesCompanion.insert(id: 'plank', name: 'Planche', nameEn: const Value('Plank'), equipmentId: const Value('bodyweight'), category: const Value('isolation'), movementType: const Value('core'), muscleProfile: const Value('{"abs": 1.0}'), isBodyweight: const Value(true), defaultRest: const Value(60)),
        ExercisesCompanion.insert(id: 'cable_crunch', name: 'Crunch Poulie', nameEn: const Value('Cable Crunch'), equipmentId: const Value('cable'), category: const Value('isolation'), movementType: const Value('core'), muscleProfile: const Value('{"abs": 1.0}'), defaultRest: const Value(60)),
      ]);
    });
  }

  // ==================== EXERCISE QUERIES ====================

  Future<List<Exercise>> getAllExercises() => select(exercises).get();

  Future<Exercise?> getExerciseById(String id) =>
      (select(exercises)..where((e) => e.id.equals(id))).getSingleOrNull();

  Stream<List<Exercise>> watchAllExercises() => select(exercises).watch();

  Future<List<Exercise>> searchExercises(String query) =>
      (select(exercises)..where((e) => e.name.contains(query) | e.nameEn.contains(query))).get();

  // ==================== WORKOUT QUERIES ====================

  Future<String> createWorkout({String? name, double? bodyweight}) async {
    final id = _generateUuid();
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch ~/ 1000;

    await into(workouts).insert(WorkoutsCompanion.insert(
      id: id,
      name: Value(name),
      date: now.toIso8601String().substring(0, 10),
      startedAt: timestamp,
      bodyweight: Value(bodyweight),
    ));

    // Save session state for crash recovery
    await _saveSessionState(workoutId: id);

    return id;
  }

  Future<Workout?> getActiveWorkout() =>
      (select(workouts)..where((w) => w.status.equals('active'))).getSingleOrNull();

  Future<List<Workout>> getRecentWorkouts({int limit = 20}) =>
      (select(workouts)
            ..orderBy([(w) => OrderingTerm.desc(w.startedAt)])
            ..limit(limit))
          .get();

  Stream<Workout?> watchActiveWorkout() =>
      (select(workouts)..where((w) => w.status.equals('active'))).watchSingleOrNull();

  Future<void> finishWorkout(String workoutId) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await (update(workouts)..where((w) => w.id.equals(workoutId))).write(
      WorkoutsCompanion(
        status: const Value('finished'),
        finishedAt: Value(timestamp),
        updatedAt: Value(timestamp),
      ),
    );
    await _clearSessionState();
  }

  Future<void> abandonWorkout(String workoutId) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await (update(workouts)..where((w) => w.id.equals(workoutId))).write(
      WorkoutsCompanion(
        status: const Value('abandoned'),
        finishedAt: Value(timestamp),
        updatedAt: Value(timestamp),
      ),
    );
    await _clearSessionState();
  }

  // ==================== SET QUERIES ====================

  Future<String> addSet({
    required String workoutId,
    required String exerciseId,
    required int setNumber,
    required double weight,
    required int reps,
    double? rpe,
    int tags = 0,
  }) async {
    final id = _generateUuid();
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await into(sets).insert(SetsCompanion.insert(
      id: id,
      workoutId: workoutId,
      exerciseId: exerciseId,
      setNumber: setNumber,
      weight: Value(weight),
      reps: Value(reps),
      rpe: Value(rpe),
      tags: Value(tags),
      performedAt: timestamp,
    ));

    return id;
  }

  Future<List<Set>> getSetsForWorkout(String workoutId) =>
      (select(sets)
            ..where((s) => s.workoutId.equals(workoutId))
            ..orderBy([(s) => OrderingTerm.asc(s.performedAt)]))
          .get();

  Stream<List<Set>> watchSetsForWorkout(String workoutId) =>
      (select(sets)
            ..where((s) => s.workoutId.equals(workoutId))
            ..orderBy([(s) => OrderingTerm.asc(s.performedAt)]))
          .watch();

  Future<Set?> getLastSetForExercise(String exerciseId) =>
      (select(sets)
            ..where((s) => s.exerciseId.equals(exerciseId) & s.tags.bitwiseAnd(1).equals(0)) // Exclude warmup
            ..orderBy([(s) => OrderingTerm.desc(s.performedAt)])
            ..limit(1))
          .getSingleOrNull();

  Future<void> deleteSet(String setId) =>
      (delete(sets)..where((s) => s.id.equals(setId))).go();

  Future<void> updateSet(String setId, {double? weight, int? reps, double? rpe, int? tags}) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await (update(sets)..where((s) => s.id.equals(setId))).write(
      SetsCompanion(
        weight: weight != null ? Value(weight) : const Value.absent(),
        reps: reps != null ? Value(reps) : const Value.absent(),
        rpe: rpe != null ? Value(rpe) : const Value.absent(),
        tags: tags != null ? Value(tags) : const Value.absent(),
        updatedAt: Value(timestamp),
      ),
    );
  }

  // ==================== SESSION STATE (Crash Recovery) ====================

  Future<SessionStateData?> getSessionState() =>
      (select(sessionState)..where((s) => s.id.equals('current'))).getSingleOrNull();

  Future<void> _saveSessionState({
    String? workoutId,
    int? exerciseIdx,
    int? setIdx,
    double? scrollPos,
    int? timerEnd,
    int? timerDuration,
    double? inputWeight,
    int? inputReps,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await into(sessionState).insertOnConflictUpdate(
      SessionStateCompanion.insert(
        id: const Value('current'),
        workoutId: Value(workoutId),
        currentExerciseIdx: Value(exerciseIdx ?? 0),
        currentSetIdx: Value(setIdx ?? 0),
        scrollPosition: Value(scrollPos),
        restTimerEnd: Value(timerEnd),
        restTimerDuration: Value(timerDuration),
        inputWeight: Value(inputWeight),
        inputReps: Value(inputReps),
        lastUpdated: Value(timestamp),
      ),
    );
  }

  Future<void> updateSessionState({
    int? exerciseIdx,
    int? setIdx,
    double? scrollPos,
    int? timerEnd,
    int? timerDuration,
    double? inputWeight,
    int? inputReps,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await (update(sessionState)..where((s) => s.id.equals('current'))).write(
      SessionStateCompanion(
        currentExerciseIdx: exerciseIdx != null ? Value(exerciseIdx) : const Value.absent(),
        currentSetIdx: setIdx != null ? Value(setIdx) : const Value.absent(),
        scrollPosition: scrollPos != null ? Value(scrollPos) : const Value.absent(),
        restTimerEnd: Value(timerEnd),
        restTimerDuration: Value(timerDuration),
        inputWeight: inputWeight != null ? Value(inputWeight) : const Value.absent(),
        inputReps: inputReps != null ? Value(inputReps) : const Value.absent(),
        lastUpdated: Value(timestamp),
      ),
    );
  }

  Future<void> _clearSessionState() =>
      (delete(sessionState)..where((s) => s.id.equals('current'))).go();

  // ==================== STATISTICS ====================

  Future<double> getTotalVolumeForWorkout(String workoutId) async {
    final workoutSets = await getSetsForWorkout(workoutId);
    double total = 0;
    for (final set in workoutSets) {
      if ((set.tags & 1) == 0) {
        // Not warmup
        total += set.weight * set.reps;
      }
    }
    return total;
  }

  // ==================== UTILITIES ====================

  String _generateUuid() {
    // Simple UUID v4 generation
    final random = DateTime.now().millisecondsSinceEpoch;
    return '${random.toRadixString(16)}-${(random ~/ 1000).toRadixString(16)}-4${(random % 1000).toRadixString(16)}-${(random ~/ 100).toRadixString(16)}-${random.toRadixString(16)}';
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'ironlog.db'));
    return NativeDatabase.createInBackground(file);
  });
}
