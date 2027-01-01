import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import 'database_provider.dart';

enum SellViewMode { grid, list }

class SellViewModeNotifier extends StateNotifier<SellViewMode> {
  static const _viewModeKey = 'sell_view_mode';
  final FlutterSecureStorage _storage;

  SellViewModeNotifier([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(),
        super(SellViewMode.grid) {
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await _storage.read(key: _viewModeKey);
      if (raw == 'list' && mounted) {
        state = SellViewMode.list;
      }
    } catch (_) {}
  }

  Future<void> setMode(SellViewMode mode) async {
    state = mode;
    try {
      await _storage.write(key: _viewModeKey, value: mode.name);
    } catch (_) {}
  }
}

final sellViewModeProvider =
    StateNotifierProvider<SellViewModeNotifier, SellViewMode>((ref) {
  return SellViewModeNotifier();
});

enum ProductCategory {
  all('All', null),
  food('Food', 'food'),
  beer('Beer', 'beer'),
  spirits('Spirits', 'spirits'),
  wine('Wine', 'wine'),
  cocktails('Cocktails', 'cocktails'),
  softDrink('Soft Drinks', 'soft_drink');

  final String label;
  final String? dbValue;
  const ProductCategory(this.label, this.dbValue);
}

/// Selected category dbValue (`null` means "All")
final selectedCategoryProvider = StateProvider<String?>(
  (ref) => null,
);

final productSearchQueryProvider = StateProvider<String>(
  (ref) => '',
);

final productsProvider = StreamProvider<List<Product>>((ref) {
  final db       = ref.watch(databaseProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query    = ref.watch(productSearchQueryProvider).toLowerCase().trim();
  final shopInv  = ref.watch(activeShopInventoryMapProvider);

  final baseStream = category == null
      ? db.productDao.watchAll()
      : db.productDao.watchByCategory(category);

  return baseStream.map((products) {
    final mapped = products.map((p) {
      final inv = shopInv[p.id];
      if (inv == null) return p;
      return p.copyWith(
        stockQuantity: inv.stockQuantity,
        lowStockThreshold: inv.lowStockThreshold,
      );
    });
    if (query.isEmpty) return mapped.toList();
    return mapped.where((p) => p.name.toLowerCase().contains(query)).toList();
  });
});
