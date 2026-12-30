import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/orders_table.dart';
import '../tables/order_items_table.dart';
import '../tables/products_table.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [Orders, OrderItems, Products])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  /// Watch today's orders, newest first.
  Stream<List<Order>> watchToday() {
    final today = DateTime.now();
    final prefix =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return (select(orders)
          ..where((t) => t.createdAt.like('$prefix%'))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Watch all orders, newest first.
  Stream<List<Order>> watchAll() =>
      (select(orders)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  /// Get line items for a specific order.
  Future<List<OrderItem>> getItemsFor(String orderId) =>
      (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();

  /// Watch line items for a specific order.
  Stream<List<OrderItem>> watchItemsFor(String orderId) =>
      (select(orderItems)..where((t) => t.orderId.equals(orderId))).watch();

  /// Watch all order items.
  Stream<List<OrderItem>> watchAllItems() => select(orderItems).watch();

  /// Orders that haven't been synced to Supabase yet.
  Future<List<Order>> getUnsynced() =>
      (select(orders)..where((t) => t.syncedAt.isNull())).get();

  /// Insert a full order + its line items atomically, and deduct purchased inventory stock.
  Future<void> insertFullOrder({
    required OrdersCompanion order,
    required List<OrderItemsCompanion> items,
  }) =>
      transaction(() async {
        await into(orders).insert(order);
        await batch((b) => b.insertAll(orderItems, items));

        // Deduct inventory stock atomically for each purchased product
        for (final item in items) {
          final pid = item.productId.value;
          final qty = item.quantity.value;
          if (pid != null && pid.isNotEmpty) {
            final prod = await (select(products)..where((t) => t.id.equals(pid))).getSingleOrNull();
            if (prod != null) {
              final newStock = (prod.stockQuantity - qty).clamp(0, 999999);
              await (update(products)..where((t) => t.id.equals(pid))).write(
                ProductsCompanion(
                  stockQuantity: Value(newStock),
                  updatedAt: Value(DateTime.now().toIso8601String()),
                  syncedAt: const Value(null),
                ),
              );
            }
          }
        }
      });

  /// Mark an order as synced.
  Future<void> markSynced(String orderId) =>
      (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(syncedAt: Value(DateTime.now().toIso8601String())),
      );

  /// Update an order's orderNumber (e.g., to resolve a remote unique constraint collision).
  Future<void> updateOrderNumber(String orderId, String newOrderNumber) =>
      (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(orderNumber: Value(newOrderNumber)),
      );

  /// Upsert remote orders and their line items into local SQLite database (for cloud sync/recovery).
  Future<void> upsertRemoteOrders({
    required List<OrdersCompanion> remoteOrders,
    required List<OrderItemsCompanion> remoteItems,
  }) =>
      transaction(() async {
        for (final o in remoteOrders) {
          await into(orders).insertOnConflictUpdate(o);
        }
        for (final item in remoteItems) {
          await into(orderItems).insertOnConflictUpdate(item);
        }
      });
}
