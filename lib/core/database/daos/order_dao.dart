import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/orders_table.dart';
import '../tables/order_items_table.dart';
import '../tables/products_table.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [Orders, OrderItems, Products])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  /// Watch today's completed/voided orders (excludes open pending tabs), newest first.
  Stream<List<Order>> watchToday() {
    final today = DateTime.now();
    final prefix =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return (select(orders)
          ..where((t) => t.createdAt.like('$prefix%') & t.status.equals('pending').not())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Watch all completed/voided orders (excludes open pending tabs), newest first.
  Stream<List<Order>> watchAll() =>
      (select(orders)
            ..where((t) => t.status.equals('pending').not())
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  /// Watch all open tabs (`status == 'pending'`), newest first.
  Stream<List<Order>> watchOpenTabs() =>
      (select(orders)
            ..where((t) => t.status.equals('pending'))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  /// Fetch all orders regardless of status (used by SyncEngine to protect unsynced local tabs & orders).
  Future<List<Order>> getAllOrdersIncludingPending() => select(orders).get();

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

  /// Atomically append items to an existing open tab (`status == 'pending'`),
  /// deduct product stock, and recalculate subtotal/tax/total.
  Future<void> addItemsToTab({
    required String orderId,
    required List<OrderItemsCompanion> newItems,
    required bool isTaxEnabled,
    required double taxRate,
  }) =>
      transaction(() async {
        final existingOrder = await (select(orders)..where((t) => t.id.equals(orderId))).getSingleOrNull();
        if (existingOrder == null) {
          throw StateError('Open tab not found.');
        }
        if (existingOrder.status != 'pending') {
          throw StateError('This order is already ${existingOrder.status} and cannot be modified.');
        }

        final existingItems = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();

        for (final item in newItems) {
          final pid = item.productId.value;
          final qty = item.quantity.value;

          if (pid != null && pid.isNotEmpty) {
            final prod = await (select(products)..where((t) => t.id.equals(pid))).getSingleOrNull();
            if (prod == null || !prod.isActive) {
              throw StateError('${item.productName.value} is no longer available.');
            }
            if (prod.stockQuantity < qty) {
              throw StateError('${item.productName.value} only has ${prod.stockQuantity} in stock.');
            }
            final newStock = (prod.stockQuantity - qty).clamp(0, 999999);
            await (update(products)..where((t) => t.id.equals(pid))).write(
              ProductsCompanion(
                stockQuantity: Value(newStock),
                updatedAt: Value(DateTime.now().toIso8601String()),
                syncedAt: const Value(null),
              ),
            );
          }

          final match = existingItems.where((e) => e.productId == pid && pid != null).firstOrNull;
          if (match != null) {
            final updatedQty = match.quantity + qty;
            final updatedLineTotal = double.parse((match.unitPrice * updatedQty).toStringAsFixed(2));
            await (update(orderItems)..where((t) => t.id.equals(match.id))).write(
              OrderItemsCompanion(
                quantity: Value(updatedQty),
                lineTotal: Value(updatedLineTotal),
              ),
            );
          } else {
            await into(orderItems).insert(item);
          }
        }

        final allTabItems = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
        final newSubtotal = double.parse(
          allTabItems.fold(0.0, (s, i) => s + i.lineTotal).toStringAsFixed(2),
        );
        final newTax = isTaxEnabled
            ? double.parse((newSubtotal * (taxRate / 100.0)).toStringAsFixed(2))
            : 0.0;
        final newTotal = double.parse((newSubtotal + newTax).toStringAsFixed(2));

        await (update(orders)..where((t) => t.id.equals(orderId))).write(
          OrdersCompanion(
            subtotal: Value(newSubtotal),
            taxAmount: Value(newTax),
            total: Value(newTotal),
            syncedAt: const Value(null),
          ),
        );
      });

  /// Settle an open tab (`pending` -> `paid`) with the chosen payment method.
  Future<void> settleTab({
    required String orderId,
    required String paymentMethod,
  }) =>
      transaction(() async {
        final existingOrder = await (select(orders)..where((t) => t.id.equals(orderId))).getSingleOrNull();
        if (existingOrder == null) {
          throw StateError('Open tab not found.');
        }
        if (existingOrder.status != 'pending') {
          throw StateError('Only open tabs can be settled.');
        }

        await (update(orders)..where((t) => t.id.equals(orderId))).write(
          OrdersCompanion(
            status: const Value('paid'),
            paymentMethod: Value(paymentMethod),
            syncedAt: const Value(null),
          ),
        );
      });

  /// Atomically void an order (`status` -> `'voided'`) and restore deducted product stock.
  Future<void> voidOrder(String orderId) =>
      transaction(() async {
        final existingOrder = await (select(orders)..where((t) => t.id.equals(orderId))).getSingleOrNull();
        if (existingOrder == null) {
          throw StateError('Order not found.');
        }
        if (existingOrder.status == 'voided') {
          throw StateError('Order is already voided.');
        }

        final items = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
        for (final item in items) {
          final pid = item.productId;
          if (pid != null && pid.isNotEmpty) {
            final prod = await (select(products)..where((t) => t.id.equals(pid))).getSingleOrNull();
            if (prod != null) {
              await (update(products)..where((t) => t.id.equals(pid))).write(
                ProductsCompanion(
                  stockQuantity: Value(prod.stockQuantity + item.quantity),
                  updatedAt: Value(DateTime.now().toIso8601String()),
                  syncedAt: const Value(null),
                ),
              );
            }
          }
        }

        await (update(orders)..where((t) => t.id.equals(orderId))).write(
          const OrdersCompanion(
            status: Value('voided'),
            syncedAt: Value(null),
          ),
        );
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
