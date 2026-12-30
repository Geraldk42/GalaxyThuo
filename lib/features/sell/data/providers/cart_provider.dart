import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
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

  Future<void> completeSale({
    required PaymentMethod payment,
    String? customerName,
  }) async {
    if (state.isEmpty) return;
    final db           = _ref.read(databaseProvider);
    final currentStaff = _ref.read(currentStaffProvider);

    // Live inventory pre-flight validation before committing order
    for (final item in state) {
      final product = await db.productDao.findById(item.productId);
      if (product == null || !product.isActive) {
        throw StateError('${item.productName} is no longer available in the catalog.');
      }
      if (item.quantity > product.stockQuantity) {
        throw StateError(
          'Cannot complete sale: ${item.productName} only has ${product.stockQuantity} in stock, but ${item.quantity} are in cart.',
        );
      }
    }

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
    clear();

    // Trigger non-blocking cloud backup sync
    _ref.read(syncProvider.notifier).syncNow();
  }
}
