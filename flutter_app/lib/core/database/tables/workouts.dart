import 'package:drift/drift.dart';

/// Workouts table - training sessions
class Workouts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().nullable()();
  TextColumn get date => text()(); // ISO 8601: 'YYYY-MM-DD'
  IntColumn get startedAt => integer()();
  IntColumn get finishedAt => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  RealColumn get bodyweight => real().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get mood => integer().nullable()();
  IntColumn get energyLevel => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();
  IntColumn get updatedAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Workout exercises - exercises planned for a workout
class WorkoutExercises extends Table {
  TextColumn get id => text()();
  TextColumn get workoutId => text().references(Workouts, #id)();
  TextColumn get exerciseId => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get targetSets => integer().nullable()();
  TextColumn get targetReps => text().nullable()();
  RealColumn get targetWeight => real().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}
