import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/products_table.dart';
import 'tables/orders_table.dart';
import 'tables/order_items_table.dart';
import 'daos/product_dao.dart';
import 'daos/order_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Products, Orders, OrderItems],
  daos: [ProductDao, OrderDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(products, products.stockQuantity);
        await m.addColumn(products, products.lowStockThreshold);
      }
      if (from < 3) {
        await m.addColumn(orders, orders.cashierId);
        await m.addColumn(orders, orders.cashierName);
      }
      if (from < 4) {
        await m.addColumn(products, products.barcode);
      }
    },
  );

  /// Danger Zone: Wipes local orders, order items, and products
  Future<void> clearAllData() => transaction(() async {
    await delete(orderItems).go();
    await delete(orders).go();
    await delete(products).go();
  });

  /// Backward compatibility alias
  Future<void> clearAllDataAndReseed() => clearAllData();

  /// Legacy sample seed product UUIDs (from initial versions)
  static const legacySeedProductIds = [
    '22b5baf3-7cfa-45f4-826f-db9df612f980',
    'b3280b3c-9693-4acb-b296-ab59afc6ea9d',
    'e67ccd80-052d-4051-910d-e8d0b14bd45e',
    '41e65342-613c-4046-8a52-d7ebeb6c7d47',
    '6a42b858-55ad-40c9-b0cb-b5aea223d0d8',
    'e8fa6310-541f-4517-a642-a43a3c2f3867',
    'dd01b912-be06-439f-991e-28cdc1228718',
    'fd87a0d3-8356-47e9-b707-b8e4ca2cefb2',
    '42b3bccc-5234-47ac-a587-dc829b2f0fac',
    'eba73597-6a6d-4e46-96eb-8885850cc818',
    '9d5c985b-a09c-42e2-80f1-51ca3515bcbf',
    'c7a41339-bd79-4179-bbb8-7b7f451cab2d',
  ];

  /// Purge legacy sample seeded products from the local database
  Future<int> purgeLegacySeedProducts() async {
    return (delete(products)..where((tbl) => tbl.id.isIn(legacySeedProductIds))).go();
  }
}

/// Opens (or creates) the SQLite file in the app's documents folder.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir  = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'galaxythuo.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
