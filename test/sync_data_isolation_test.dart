import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/database/app_database.dart';
import 'package:galaxythuo/core/sync/sync_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SupabaseClient client;
  late FlutterSecureStorage storage;
  late SyncEngine engine;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = const FlutterSecureStorage();
    db = AppDatabase(NativeDatabase.memory());
    // Create client without logging in -> client.auth.currentUser is null
    client = SupabaseClient('https://dummy-test.supabase.co', 'dummy-anon-key');
    engine = SyncEngine(db: db, client: client, storage: storage);
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncEngine Data Isolation Tests for Unlinked Users', () {
    test('Unlinked user: currentUser is null', () {
      expect(client.auth.currentUser, isNull);
    });

    test('syncAll skips cloud sync completely when unlinked and returns success', () async {
      final result = await engine.syncAll();

      expect(result.success, isTrue);
      expect(result.ordersPushed, 0);
      expect(result.ordersPulled, 0);
      expect(result.productsPulled, 0);
      expect(result.productsPushed, 0);
      expect(result.errorMessage, isNull);
    });

    test('pushUnsyncedProducts returns 0 and leaves products local when unlinked', () async {
      // Seed an unsynced product into SQLite
      await db.productDao.upsertProduct(ProductsCompanion(
        id: const Value('748b9907-7d52-4cf0-94e8-f739fa5a9eb0'),
        name: const Value('Local Brownie'),
        category: const Value('cake'),
        price: const Value(250.0),
        createdAt: Value(DateTime.now().toIso8601String()),
        updatedAt: Value(DateTime.now().toIso8601String()),
        syncedAt: const Value(null),
      ));

      final unsyncedBefore = await db.productDao.getUnsynced();
      expect(unsyncedBefore.length, 1);

      // Attempt push
      final pushedCount = await engine.pushUnsyncedProducts();
      expect(pushedCount, 0);

      // Verify product is still in local database and still marked unsynced
      final unsyncedAfter = await db.productDao.getUnsynced();
      expect(unsyncedAfter.length, 1);
      expect(unsyncedAfter.first.name, 'Local Brownie');
      expect(unsyncedAfter.first.syncedAt, isNull);
    });

    test('pushUnsyncedOrders returns 0 and leaves orders local when unlinked', () async {
      // Seed an unsynced order into SQLite
      await db.orderDao.insertFullOrder(
        order: OrdersCompanion(
          id: const Value('9a3b6801-b28e-4a6c-9418-477759ad45cc'),
          orderNumber: const Value('ORD-TEST-001'),
          subtotal: const Value(500.0),
          taxAmount: const Value(80.0),
          total: const Value(580.0),
          paymentMethod: const Value('cash'),
          status: const Value('paid'),
          createdAt: Value(DateTime.now().toIso8601String()),
          syncedAt: const Value(null),
        ),
        items: [],
      );

      final unsyncedOrders = await db.orderDao.getUnsynced();
      expect(unsyncedOrders.length, 1);

      // Attempt push
      final pushedCount = await engine.pushUnsyncedOrders();
      expect(pushedCount, 0);

      // Verify order is still local and unsynced
      final unsyncedAfter = await db.orderDao.getUnsynced();
      expect(unsyncedAfter.length, 1);
      expect(unsyncedAfter.first.orderNumber, 'ORD-TEST-001');
      expect(unsyncedAfter.first.syncedAt, isNull);
    });

    test('pullProducts returns 0 and does not fetch foreign remote products when unlinked', () async {
      final pulledCount = await engine.pullProducts();
      expect(pulledCount, 0);

      final localProducts = await db.productDao.watchAll().first;
      expect(localProducts, isEmpty);
    });

    test('pullOrders returns 0 and does not fetch foreign remote orders when unlinked', () async {
      final pulledCount = await engine.pullOrders();
      expect(pulledCount, 0);

      final localOrders = await db.orderDao.watchAll().first;
      expect(localOrders, isEmpty);
    });

    test('deleteProduct deletes locally without cloud errors or tombstones when unlinked', () async {
      const prodId = '748b9907-7d52-4cf0-94e8-f739fa5a9eb0';
      await db.productDao.upsertProduct(ProductsCompanion(
        id: const Value(prodId),
        name: const Value('Local Candy'),
        category: const Value('candy'),
        price: const Value(50.0),
        createdAt: Value(DateTime.now().toIso8601String()),
        updatedAt: Value(DateTime.now().toIso8601String()),
      ));

      expect((await db.productDao.watchAll().first).length, 1);

      await engine.deleteProduct(prodId);

      // Deleted from local database
      expect((await db.productDao.watchAll().first), isEmpty);
      // Tombstone is not needed because unlinked accounts never pull remote data
      final pending = await engine.getPendingDeletes();
      expect(pending, isEmpty);
    });

    test('flushPendingDeletes returns early without network call when unlinked', () async {
      // Manually stage a pending delete
      await engine.stagePendingDelete('some-old-uuid');
      expect(await engine.getPendingDeletes(), contains('some-old-uuid'));

      // Flush should do nothing when unlinked
      await engine.flushPendingDeletes();

      // The staged id is untouched
      expect(await engine.getPendingDeletes(), contains('some-old-uuid'));
    });
  });
}
