import 'package:drift/drift.dart';

/// Exercises table - catalog of available exercises
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameEn => text().nullable()();
  TextColumn get equipmentId => text().nullable()();
  TextColumn get category => text().withDefault(const Constant('compound'))();
  TextColumn get movementType => text().withDefault(const Constant('other'))();
  TextColumn get muscleProfile => text().withDefault(const Constant('{}'))();
  BoolColumn get isUnilateral => boolean().withDefault(const Constant(false))();
  BoolColumn get isBodyweight => boolean().withDefault(const Constant(false))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get defaultRest => integer().withDefault(const Constant(90))();
  TextColumn get instructions => text().nullable()();
  IntColumn get createdAt => integer().withDefault(Constant(DateTime.now().millisecondsSinceEpoch ~/ 1000))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Equipment table - types of gym equipment
class Equipment extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  RealColumn get defaultWeight => real().withDefault(const Constant(0.0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Muscle groups for heatmap
class MuscleGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get displayName => text()();
  TextColumn get bodyRegion => text()();

  @override
  Set<Column> get primaryKey => {id};
}
