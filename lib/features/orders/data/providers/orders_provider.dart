import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/security/auth_state_provider.dart';
import '../../../sell/data/providers/database_provider.dart';

enum OrderPaymentFilter { all, cash, mpesa, card }

extension OrderPaymentFilterExt on OrderPaymentFilter {
  String get label => switch (this) {
        OrderPaymentFilter.all => 'All',
        OrderPaymentFilter.cash => 'Cash 💵',
        OrderPaymentFilter.mpesa => 'M-Pesa 📱',
        OrderPaymentFilter.card => 'Card 💳',
      };
}

/// Active payment method filter
final orderPaymentFilterProvider = StateProvider<OrderPaymentFilter>((ref) {
  return OrderPaymentFilter.all;
});

/// Reactive stream of today's orders (scoped to current cashier if not owner)
final todayOrdersProvider = StreamProvider<List<Order>>((ref) {
  final db = ref.watch(databaseProvider);
  final staff = ref.watch(currentStaffProvider);
  final stream = db.orderDao.watchToday();
  if (staff.isOwner) return stream;
  return stream.map(
    (orders) => orders.where((o) => o.cashierId == staff.id).toList(),
  );
});

/// Reactive stream of all orders (scoped to current cashier if not owner)
final allOrdersProvider = StreamProvider<List<Order>>((ref) {
  final db = ref.watch(databaseProvider);
  final staff = ref.watch(currentStaffProvider);
  final stream = db.orderDao.watchAll();
  if (staff.isOwner) return stream;
  return stream.map(
    (orders) => orders.where((o) => o.cashierId == staff.id).toList(),
  );
});

/// Reactive stream of open tabs (`status == 'pending'`, scoped to current cashier if not owner)
final openTabsProvider = StreamProvider<List<Order>>((ref) {
  final db = ref.watch(databaseProvider);
  final staff = ref.watch(currentStaffProvider);
  final stream = db.orderDao.watchOpenTabs();
  if (staff.isOwner) return stream;
  return stream.map(
    (orders) => orders.where((o) => o.cashierId == staff.id).toList(),
  );
});

/// Reactive stream of items for a specific order
final orderItemsProvider =
    StreamProvider.family<List<OrderItem>, String>((ref, orderId) {
  final db = ref.watch(databaseProvider);
  return db.orderDao.watchItemsFor(orderId);
});

/// Today's orders filtered by active payment method
final filteredTodayOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(todayOrdersProvider);
  final filter = ref.watch(orderPaymentFilterProvider);

  return ordersAsync.whenData((orders) {
    if (filter == OrderPaymentFilter.all) return orders;
    return orders.where((o) => o.paymentMethod == filter.name).toList();
  });
});

/// All orders filtered by active payment method
final filteredAllOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(allOrdersProvider);
  final filter = ref.watch(orderPaymentFilterProvider);

  return ordersAsync.whenData((orders) {
    if (filter == OrderPaymentFilter.all) return orders;
    return orders.where((o) => o.paymentMethod == filter.name).toList();
  });
});
