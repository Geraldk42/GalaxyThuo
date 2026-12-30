import 'package:drift/drift.dart';

class OrderItems extends Table {
  TextColumn get id          => text()();
  TextColumn get orderId     => text()();
  TextColumn get productId   => text().nullable()();
  TextColumn get productName => text()(); // denormalized for history integrity
  RealColumn get unitPrice   => real()();
  IntColumn  get quantity    => integer()();
  RealColumn get lineTotal   => real()();

  @override
  Set<Column> get primaryKey => {id};
}
