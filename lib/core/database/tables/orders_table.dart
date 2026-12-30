import 'package:drift/drift.dart';

class Orders extends Table {
  TextColumn get id             => text()();
  TextColumn get orderNumber    => text()();
  TextColumn get customerName   => text().nullable()();
  RealColumn get subtotal       => real()();
  RealColumn get taxAmount      => real()();
  RealColumn get total          => real()();
  TextColumn get paymentMethod  => text()(); // cash | mpesa | card
  TextColumn get status         => text().withDefault(const Constant('paid'))();
  TextColumn get createdAt      => text()();
  TextColumn get syncedAt       => text().nullable()();
  TextColumn get cashierId      => text().nullable()();
  TextColumn get cashierName    => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
