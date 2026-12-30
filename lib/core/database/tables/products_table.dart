import 'package:drift/drift.dart';

class Products extends Table {
  TextColumn get id       => text()();
  TextColumn get name     => text()();
  TextColumn get category => text()(); // food | beer | spirits | wine | cocktails | soft_drink
  RealColumn get price    => real()();
  TextColumn get imageUrl => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get syncedAt  => text().nullable()();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  IntColumn get lowStockThreshold => integer().withDefault(const Constant(5))();
  TextColumn get barcode => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
