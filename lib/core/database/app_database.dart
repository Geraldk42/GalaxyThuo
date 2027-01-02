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
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createMultiShopTables();
      await _createSaasAndDispatchColumns();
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
      if (from < 5) {
        await _createMultiShopTables();
      }
      if (from < 6) {
        await _createSaasAndDispatchColumns();
      }
    },
  );

  Future<void> _createMultiShopTables() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS shops (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        location TEXT,
        is_main INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS shop_inventory (
        id TEXT PRIMARY KEY NOT NULL,
        shop_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        stock_quantity INTEGER NOT NULL DEFAULT 0,
        low_stock_threshold INTEGER NOT NULL DEFAULT 5,
        updated_at TEXT NOT NULL,
        synced_at TEXT,
        UNIQUE(shop_id, product_id)
      )
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_shop_inventory_shop ON shop_inventory(shop_id)
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS stock_transfers (
        id TEXT PRIMARY KEY NOT NULL,
        transfer_number TEXT NOT NULL,
        from_shop_id TEXT NOT NULL,
        from_shop_name TEXT NOT NULL,
        to_shop_id TEXT NOT NULL,
        to_shop_name TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        requested_by_id TEXT NOT NULL,
        requested_by_name TEXT NOT NULL,
        approved_by_id TEXT,
        approved_by_name TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS stock_consumptions (
        id TEXT PRIMARY KEY NOT NULL,
        shop_id TEXT NOT NULL,
        shop_name TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        total_value REAL NOT NULL,
        reason TEXT NOT NULL,
        consumed_by_id TEXT NOT NULL,
        consumed_by_name TEXT NOT NULL,
        auth_method TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS product_categories (
        id TEXT PRIMARY KEY NOT NULL,
        db_value TEXT NOT NULL UNIQUE,
        label TEXT NOT NULL,
        emoji TEXT NOT NULL DEFAULT '🏷️',
        color_hex TEXT NOT NULL DEFAULT '#D97706',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    // Safely add shop tracking columns to orders if not already present
    try {
      await customStatement('ALTER TABLE orders ADD COLUMN shop_id TEXT');
    } catch (_) {}
    try {
      await customStatement('ALTER TABLE orders ADD COLUMN shop_name TEXT');
    } catch (_) {}
  }

  Future<void> _createSaasAndDispatchColumns() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS store_profiles (
        id TEXT PRIMARY KEY NOT NULL,
        business_name TEXT NOT NULL DEFAULT 'DukaFlow Store',
        theme_color_hex TEXT NOT NULL DEFAULT '#D97706',
        has_warehouse INTEGER NOT NULL DEFAULT 1,
        onboarding_completed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    final cols = [
      "ALTER TABLE shops ADD COLUMN shop_type TEXT NOT NULL DEFAULT 'shop'",
      'ALTER TABLE stock_transfers ADD COLUMN dispatched_by_id TEXT',
      'ALTER TABLE stock_transfers ADD COLUMN dispatched_by_name TEXT',
      'ALTER TABLE stock_transfers ADD COLUMN dispatched_at TEXT',
      'ALTER TABLE stock_transfers ADD COLUMN received_by_id TEXT',
      'ALTER TABLE stock_transfers ADD COLUMN received_by_name TEXT',
      'ALTER TABLE stock_transfers ADD COLUMN received_at TEXT',
    ];
    for (final sql in cols) {
      try {
        await customStatement(sql);
      } catch (_) {}
    }
  }

  /// Danger Zone: Wipes local orders, order items, products, and multi-shop tables
  Future<void> clearAllData() => transaction(() async {
    await delete(orderItems).go();
    await delete(orders).go();
    await delete(products).go();
    await customStatement('DELETE FROM stock_consumptions');
    await customStatement('DELETE FROM stock_transfers');
    await customStatement('DELETE FROM shop_inventory');
    await customStatement('DELETE FROM shops');
    await customStatement('DELETE FROM product_categories');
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
