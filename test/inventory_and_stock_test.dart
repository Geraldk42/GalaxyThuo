import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/database/app_database.dart';
import 'package:galaxythuo/features/sell/data/providers/cart_provider.dart';
import 'package:galaxythuo/features/settings/data/providers/tax_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  final dummyInStockProduct = Product(
    id: 'prod-1',
    name: 'Vanilla Cupcake',
    category: 'cake',
    price: 150.0,
    imageUrl: null,
    stockQuantity: 5,
    lowStockThreshold: 3,
    isActive: true,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
  );

  final dummyLowStockProduct = Product(
    id: 'prod-2',
    name: 'Chocolate Truffle',
    category: 'candy',
    price: 50.0,
    imageUrl: null,
    stockQuantity: 2,
    lowStockThreshold: 3,
    isActive: true,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
  );

  final dummyDepletedProduct = Product(
    id: 'prod-3',
    name: 'Strawberry Gelato',
    category: 'ice_cream',
    price: 200.0,
    imageUrl: null,
    stockQuantity: 0,
    lowStockThreshold: 5,
    isActive: true,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
  );

  group('Inventory & Stock Logic Tests', () {
    test('Low stock threshold detects low and depleted stock', () {
      // In stock
      expect(dummyInStockProduct.stockQuantity > dummyInStockProduct.lowStockThreshold, isTrue);

      // Low stock
      expect(dummyLowStockProduct.stockQuantity <= dummyLowStockProduct.lowStockThreshold, isTrue);
      expect(dummyLowStockProduct.stockQuantity > 0, isTrue);

      // Out of stock
      expect(dummyDepletedProduct.stockQuantity <= 0, isTrue);
    });

    test('CartNotifier rejects adding out-of-stock product', () {
      final container = ProviderContainer();
      final cart = container.read(cartProvider.notifier);

      final added = cart.addItem(dummyDepletedProduct);
      expect(added, isFalse);
      expect(cart.state.isEmpty, isTrue);
    });

    test('CartNotifier allows adding in-stock product and respects maximum stock (tax off by default)', () {
      final container = ProviderContainer();
      final cart = container.read(cartProvider.notifier);

      // Verify tax defaults to off
      expect(container.read(taxEnabledProvider), isFalse);

      // Product has stock = 5
      expect(cart.addItem(dummyInStockProduct), isTrue);
      expect(cart.state.length, 1);
      expect(cart.state.first.quantity, 1);

      // Increment up to available stock (5)
      expect(cart.increment('prod-1', dummyInStockProduct.stockQuantity), isTrue); // 2
      expect(cart.increment('prod-1', dummyInStockProduct.stockQuantity), isTrue); // 3
      expect(cart.increment('prod-1', dummyInStockProduct.stockQuantity), isTrue); // 4
      expect(cart.increment('prod-1', dummyInStockProduct.stockQuantity), isTrue); // 5
      expect(cart.state.first.quantity, 5);

      // Incrementing beyond available stock is rejected
      expect(cart.increment('prod-1', dummyInStockProduct.stockQuantity), isFalse);
      expect(cart.state.first.quantity, 5);

      // Tax defaults to OFF: tax is 0, total equals subtotal
      expect(cart.subtotal, 5 * 150.0);
      expect(cart.tax, 0.0);
      expect(cart.total, 750.0);
    });

    test('CartNotifier enforces item.maxStock even when increment() is called without maxStock param', () {
      final container = ProviderContainer();
      final cart = container.read(cartProvider.notifier);

      expect(cart.addItem(dummyLowStockProduct), isTrue); // stock is 2
      expect(cart.state.first.maxStock, 2);
      expect(cart.state.first.quantity, 1);

      // increment without second argument uses item.maxStock
      expect(cart.increment('prod-2'), isTrue); // 2
      expect(cart.state.first.quantity, 2);

      // Next increment must fail because maxStock (2) is reached
      expect(cart.increment('prod-2'), isFalse);
      expect(cart.state.first.quantity, 2);

      // Re-adding the product via addItem also respects maxStock
      expect(cart.addItem(dummyLowStockProduct), isFalse);
      expect(cart.state.first.quantity, 2);
    });

    test('CartNotifier calculates 16% VAT when tax is toggled on', () async {
      final container = ProviderContainer();
      final cart = container.read(cartProvider.notifier);

      // Enable tax
      await container.read(taxSettingsProvider.notifier).setTaxEnabled(true);
      expect(container.read(taxEnabledProvider), isTrue);

      cart.addItem(dummyInStockProduct); // 150.0
      expect(cart.subtotal, 150.0);
      expect(cart.tax, 24.0); // 150 * 0.16 (default 16%)
      expect(cart.total, 174.0);

      // Custom tax rate test: change to 10%
      await container.read(taxSettingsProvider.notifier).setTaxRate(10.0);
      expect(container.read(taxRateProvider), 10.0);
      expect(cart.tax, 15.0); // 150 * 0.10
      expect(cart.total, 165.0);

      // Disable tax again
      await container.read(taxSettingsProvider.notifier).setTaxEnabled(false);
      expect(container.read(taxEnabledProvider), isFalse);
      expect(cart.tax, 0.0);
      expect(cart.total, 150.0);
    });

    test('CartNotifier decrement and remove operate correctly', () {
      final container = ProviderContainer();
      final cart = container.read(cartProvider.notifier);

      cart.addItem(dummyInStockProduct);
      cart.increment('prod-1', dummyInStockProduct.stockQuantity);
      expect(cart.state.first.quantity, 2);

      cart.decrement('prod-1');
      expect(cart.state.first.quantity, 1);

      cart.decrement('prod-1'); // reaches 0 -> removed from cart
      expect(cart.state.isEmpty, isTrue);
    });
  });
}
