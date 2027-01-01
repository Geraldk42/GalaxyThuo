import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/sync/sync_provider.dart';
import '../../../sell/data/providers/database_provider.dart';

final allManagedProductsProvider = StreamProvider<List<Product>>((ref) {
  final db = ref.watch(databaseProvider);
  final shopInv = ref.watch(activeShopInventoryMapProvider);
  return db.productDao.watchAllIncludingInactive().map((products) {
    return products.map((p) {
      final inv = shopInv[p.id];
      if (inv == null) return p;
      return p.copyWith(
        stockQuantity: inv.stockQuantity,
        lowStockThreshold: inv.lowStockThreshold,
      );
    }).toList();
  });
});

/// Selected category dbValue (`null` means "All")
final manageCategoryFilterProvider = StateProvider<String?>((ref) {
  return null;
});

final manageSearchQueryProvider = StateProvider<String>((ref) {
  return '';
});

final manageLowStockOnlyProvider = StateProvider<bool>((ref) {
  return false;
});

final lowStockCountProvider = Provider<int>((ref) {
  final products = ref.watch(allManagedProductsProvider).value ?? [];
  return products.where((p) => p.isActive && p.stockQuantity <= p.lowStockThreshold).length;
});

final filteredManagedProductsProvider =
    Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(allManagedProductsProvider);
  final category = ref.watch(manageCategoryFilterProvider);
  final query = ref.watch(manageSearchQueryProvider).toLowerCase().trim();
  final lowStockOnly = ref.watch(manageLowStockOnlyProvider);

  return productsAsync.whenData((products) {
    return products.where((p) {
      final matchesCategory = category == null || p.category == category;
      final matchesQuery =
          query.isEmpty || p.name.toLowerCase().contains(query);
      final matchesLowStock =
          !lowStockOnly || (p.stockQuantity <= p.lowStockThreshold);
      return matchesCategory && matchesQuery && matchesLowStock;
    }).toList();
  });
});

class ProductManagementController {
  final Ref _ref;

  ProductManagementController(this._ref);

  Future<void> toggleActive(String id, bool current) async {
    final db = _ref.read(databaseProvider);
    await db.productDao.toggleProductActive(id, !current);
    _ref.read(syncProvider.notifier).syncNow();
  }

  Future<void> adjustStock(String id, int delta) async {
    final db = _ref.read(databaseProvider);
    final activeShopId = _ref.read(activeShopIdProvider);
    final dao = _ref.read(multiShopDaoProvider);
    await dao.adjustShopStock(activeShopId, id, delta);
    await db.productDao.adjustStock(id, delta);
    _ref.read(multiShopRefreshProvider.notifier).state++;
    _ref.read(syncProvider.notifier).syncNow();
  }

  Future<void> deleteProduct(String id) async {
    final syncEngine = _ref.read(syncEngineProvider);
    await syncEngine.deleteProduct(id);
    _ref.read(syncProvider.notifier).syncNow();
  }

  Future<void> saveProduct(ProductsCompanion product) async {
    final db = _ref.read(databaseProvider);
    await db.productDao.upsertProduct(product);
    if (product.id.present && product.stockQuantity.present) {
      final activeShopId = _ref.read(activeShopIdProvider);
      final dao = _ref.read(multiShopDaoProvider);
      await dao.setShopStock(
        activeShopId,
        product.id.value,
        product.stockQuantity.value,
        lowStockThreshold: product.lowStockThreshold.present ? product.lowStockThreshold.value : null,
      );
      _ref.read(multiShopRefreshProvider.notifier).state++;
    }
    _ref.read(syncProvider.notifier).syncNow();
  }
}

final productManagementControllerProvider =
    Provider<ProductManagementController>((ref) {
  return ProductManagementController(ref);
});
