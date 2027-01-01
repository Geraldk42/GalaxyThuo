import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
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

/// Active shop filter for Store Owner (`null` = All Shops)
final orderShopFilterProvider = StateProvider<String?>((ref) => null);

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

/// Today's orders filtered by active payment method & shop (for Owner)
final filteredTodayOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(todayOrdersProvider);
  final filter = ref.watch(orderPaymentFilterProvider);
  final shopFilter = ref.watch(orderShopFilterProvider);
  final isOwner = ref.watch(isOwnerProvider);
  final shopMap = ref.watch(orderShopMapProvider).value ?? {};

  return ordersAsync.whenData((orders) {
    return orders.where((o) {
      final matchesPay = filter == OrderPaymentFilter.all || o.paymentMethod == filter.name;
      final matchesShop = !isOwner ||
          shopFilter == null ||
          (shopMap[o.id]?.shopId ?? 'shop-main') == shopFilter;
      return matchesPay && matchesShop;
    }).toList();
  });
});

/// All orders filtered by active payment method & shop (for Owner)
final filteredAllOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(allOrdersProvider);
  final filter = ref.watch(orderPaymentFilterProvider);
  final shopFilter = ref.watch(orderShopFilterProvider);
  final isOwner = ref.watch(isOwnerProvider);
  final shopMap = ref.watch(orderShopMapProvider).value ?? {};

  return ordersAsync.whenData((orders) {
    return orders.where((o) {
      final matchesPay = filter == OrderPaymentFilter.all || o.paymentMethod == filter.name;
      final matchesShop = !isOwner ||
          shopFilter == null ||
          (shopMap[o.id]?.shopId ?? 'shop-main') == shopFilter;
      return matchesPay && matchesShop;
    }).toList();
  });
});
