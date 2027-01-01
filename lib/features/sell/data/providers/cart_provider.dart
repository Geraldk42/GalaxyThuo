import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/security/auth_state_provider.dart';
import '../../../../core/sync/sync_provider.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../domain/cart_item.dart';
import '../../../settings/data/providers/tax_settings_provider.dart';
import 'database_provider.dart';

enum PaymentMethod { cash, mpesa, card }

extension PaymentMethodExt on PaymentMethod {
  String get label   => switch (this) { PaymentMethod.cash => 'Cash', PaymentMethod.mpesa => 'M-Pesa', PaymentMethod.card => 'Card' };
  String get dbValue => switch (this) { PaymentMethod.cash => 'cash', PaymentMethod.mpesa => 'mpesa', PaymentMethod.card => 'card' };
  String get emoji   => switch (this) { PaymentMethod.cash => '💵', PaymentMethod.mpesa => '📱', PaymentMethod.card => '💳' };
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>(
  (ref) => CartNotifier(ref),
);

/// Holds the open tab currently being appended to (null for a normal new sale/tab)
final activeTabProvider = StateProvider<Order?>((ref) => null);

class CartNotifier extends StateNotifier<List<CartItem>> {
  final Ref _ref;
  CartNotifier(this._ref) : super([]);

  bool addItem(Product product) {
    if (product.stockQuantity <= 0) return false;

    final idx = state.indexWhere((i) => i.productId == product.id);
    if (idx >= 0) {
      if (state[idx].quantity >= product.stockQuantity) return false;
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == idx)
            state[i].copyWith(
              quantity: state[i].quantity + 1,
              maxStock: product.stockQuantity,
            )
          else
            state[i],
      ];
    } else {
      state = [...state, CartItem.fromProduct(product)];
    }
    return true;
  }

  bool increment(String productId, [int? maxStock]) {
    final idx = state.indexWhere((i) => i.productId == productId);
    if (idx >= 0) {
      final effectiveMax = maxStock ?? state[idx].maxStock;
      if (state[idx].quantity >= effectiveMax) return false;
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == idx) state[i].copyWith(quantity: state[i].quantity + 1) else state[i],
      ];
      return true;
    }
    return false;
  }

  void decrement(String productId) {
    final idx = state.indexWhere((i) => i.productId == productId);
    if (idx < 0) return;
    if (state[idx].quantity <= 1) {
      remove(productId);
    } else {
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == idx) state[i].copyWith(quantity: state[i].quantity - 1) else state[i],
      ];
    }
  }

  void remove(String productId) =>
      state = state.where((i) => i.productId != productId).toList();

  void clear() => state = [];

  bool get isTaxEnabled => _ref.read(taxEnabledProvider);
  double get taxRate    => _ref.read(taxRateProvider);
  double get subtotal   => double.parse(state.fold(0.0, (s, i) => s + i.lineTotal).toStringAsFixed(2));
  double get tax        => isTaxEnabled ? double.parse((subtotal * (taxRate / 100.0)).toStringAsFixed(2)) : 0.0;
  double get total      => double.parse((subtotal + tax).toStringAsFixed(2));
  int    get itemCount  => state.fold(0, (s, i) => s + i.quantity);

  Future<void> _validateStock(AppDatabase db) async {
    final activeShopId = _ref.read(activeShopIdProvider);
    final shopDao = _ref.read(multiShopDaoProvider);
    for (final item in state) {
      final product = await db.productDao.findById(item.productId);
      if (product == null || !product.isActive) {
        throw StateError('${item.productName} is no longer available in the catalog.');
      }
      final available = await shopDao.getProductStockInShop(activeShopId, item.productId);
      if (item.quantity > available) {
        throw StateError(
          'Cannot complete sale: ${item.productName} only has $available in stock, but ${item.quantity} are in cart.',
        );
      }
    }
  }

  Future<void> _deductShopStockAndTagOrder(String? orderId) async {
    final activeShopId = _ref.read(activeShopIdProvider);
    final activeShop = _ref.read(activeShopProvider);
    final shopDao = _ref.read(multiShopDaoProvider);
    for (final item in state) {
      await shopDao.adjustShopStock(activeShopId, item.productId, -item.quantity);
    }
    if (orderId != null) {
      await shopDao.setOrderShop(orderId, activeShopId, activeShop?.name ?? 'Main Shop');
    }
    _ref.read(multiShopRefreshProvider.notifier).state++;
  }

  Future<void> completeSale({
    required PaymentMethod payment,
    String? customerName,
  }) async {
    if (state.isEmpty) return;
    final db           = _ref.read(databaseProvider);
    final currentStaff = _ref.read(currentStaffProvider);

    await _validateStock(db);

    final orderId = generateId();
    final now     = DateTime.now().toIso8601String();

    final order = OrdersCompanion(
      id:            Value(orderId),
      orderNumber:   Value(generateOrderNumber()),
      customerName:  Value(customerName),
      subtotal:      Value(subtotal),
      taxAmount:     Value(tax),
      total:         Value(total),
      paymentMethod: Value(payment.dbValue),
      status:        const Value('paid'),
      cashierId:     Value(currentStaff.id),
      cashierName:   Value(currentStaff.name),
      createdAt:     Value(now),
    );

    final items = state.map((item) => OrderItemsCompanion(
      id:          Value(generateId()),
      orderId:     Value(orderId),
      productId:   Value(item.productId),
      productName: Value(item.productName),
      unitPrice:   Value(item.unitPrice),
      quantity:    Value(item.quantity),
      lineTotal:   Value(item.lineTotal),
    )).toList();

    await db.orderDao.insertFullOrder(order: order, items: items);
    await _deductShopStockAndTagOrder(orderId);
    clear();

    // Trigger non-blocking cloud backup sync
    _ref.read(syncProvider.notifier).syncNow();
  }

  /// Open a new pending tab (`status = 'pending'`) requiring a customer/table name.
  Future<void> openTab({required String customerName}) async {
    if (state.isEmpty) return;
    final trimmedName = customerName.trim();
    if (trimmedName.isEmpty) {
      throw StateError('Customer or table name is required to open a tab.');
    }

    final db           = _ref.read(databaseProvider);
    final currentStaff = _ref.read(currentStaffProvider);

    await _validateStock(db);

    final orderId = generateId();
    final now     = DateTime.now().toIso8601String();

    final order = OrdersCompanion(
      id:            Value(orderId),
      orderNumber:   Value(generateOrderNumber()),
      customerName:  Value(trimmedName),
      subtotal:      Value(subtotal),
      taxAmount:     Value(tax),
      total:         Value(total),
      paymentMethod: const Value('cash'), // Placeholder until settled
      status:        const Value('pending'),
      cashierId:     Value(currentStaff.id),
      cashierName:   Value(currentStaff.name),
      createdAt:     Value(now),
    );

    final items = state.map((item) => OrderItemsCompanion(
      id:          Value(generateId()),
      orderId:     Value(orderId),
      productId:   Value(item.productId),
      productName: Value(item.productName),
      unitPrice:   Value(item.unitPrice),
      quantity:    Value(item.quantity),
      lineTotal:   Value(item.lineTotal),
    )).toList();

    await db.orderDao.insertFullOrder(order: order, items: items);
    await _deductShopStockAndTagOrder(orderId);
    clear();
    _ref.read(syncProvider.notifier).syncNow();
  }

  /// Append current cart items to an existing open tab.
  Future<void> addToActiveTab(Order tab) async {
    if (state.isEmpty) return;
    final db = _ref.read(databaseProvider);

    await _validateStock(db);

    final newItems = state.map((item) => OrderItemsCompanion(
      id:          Value(generateId()),
      orderId:     Value(tab.id),
      productId:   Value(item.productId),
      productName: Value(item.productName),
      unitPrice:   Value(item.unitPrice),
      quantity:    Value(item.quantity),
      lineTotal:   Value(item.lineTotal),
    )).toList();

    await db.orderDao.addItemsToTab(
      orderId: tab.id,
      newItems: newItems,
      isTaxEnabled: isTaxEnabled,
      taxRate: taxRate,
    );

    await _deductShopStockAndTagOrder(null);
    clear();
    _ref.read(activeTabProvider.notifier).state = null;
    _ref.read(syncProvider.notifier).syncNow();
  }
}
