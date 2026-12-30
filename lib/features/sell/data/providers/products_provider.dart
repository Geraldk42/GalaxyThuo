import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import 'database_provider.dart';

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

final selectedCategoryProvider = StateProvider<ProductCategory>(
  (ref) => ProductCategory.all,
);

final productSearchQueryProvider = StateProvider<String>(
  (ref) => '',
);

final productsProvider = StreamProvider<List<Product>>((ref) {
  final db       = ref.watch(databaseProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query    = ref.watch(productSearchQueryProvider).toLowerCase().trim();

  final dbCategory = category.dbValue;
  final baseStream = dbCategory == null
      ? db.productDao.watchAll()
      : db.productDao.watchByCategory(dbCategory);

  if (query.isEmpty) return baseStream;

  return baseStream.map(
    (products) => products.where((p) => p.name.toLowerCase().contains(query)).toList(),
  );
});
