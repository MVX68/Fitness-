import 'package:drift/drift.dart';
import 'package:iron_log/core/database/tables/workouts.dart';

/// Sets table - individual sets within a workout
class Sets extends Table {
  TextColumn get id => text()();
  TextColumn get workoutId => text().references(Workouts, #id)();
  TextColumn get workoutExerciseId => text().nullable()();
  TextColumn get exerciseId => text()();
  IntColumn get setNumber => integer()();
  RealColumn get weight => real().withDefault(const Constant(0.0))();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  RealColumn get rpe => real().nullable()(); // 1-10
  IntColumn get tags => integer().withDefault(const Constant(0))(); // Bitmask
  IntColumn get restTime => integer().nullable()(); // Actual rest taken
  IntColumn get plannedRest => integer().nullable()();
  RealColumn get velocity => real().nullable()(); // For VBT
  IntColumn get performedAt => integer()();
  IntColumn get createdAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();
  IntColumn get updatedAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Personal records table
class PersonalRecords extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseId => text()();
  TextColumn get recordType => text()(); // weight_1rm, weight_actual, volume_session, etc.
  RealColumn get value => real()();
  RealColumn get secondaryValue => real().nullable()();
  TextColumn get setId => text().nullable()();
  TextColumn get workoutId => text().nullable()();
  IntColumn get achievedAt => integer()();
  RealColumn get previousValue => real().nullable()();
  RealColumn get improvementPct => real().nullable()();
  IntColumn get createdAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Session state for crash recovery
class SessionState extends Table {
  TextColumn get id => text().withDefault(const Constant('current'))();
  TextColumn get workoutId => text().nullable()();
  IntColumn get currentExerciseIdx => integer().withDefault(const Constant(0))();
  IntColumn get currentSetIdx => integer().withDefault(const Constant(0))();
  RealColumn get scrollPosition => real().nullable()();
  IntColumn get restTimerEnd => integer().nullable()();
  IntColumn get restTimerDuration => integer().nullable()();
  RealColumn get inputWeight => real().nullable()();
  IntColumn get inputReps => integer().nullable()();
  IntColumn get lastUpdated => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}
