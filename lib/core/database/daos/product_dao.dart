import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/products_table.dart';

part 'product_dao.g.dart';

@DriftAccessor(tables: [Products])
class ProductDao extends DatabaseAccessor<AppDatabase> with _$ProductDaoMixin {
  ProductDao(super.db);

  /// Watch all active products (reactive — UI rebuilds on any change).
  Stream<List<Product>> watchAll() =>
      (select(products)..where((t) => t.isActive.equals(true))).watch();

  /// Watch all products including inactive/archived (for Owner Mode)
  Stream<List<Product>> watchAllIncludingInactive() =>
      (select(products)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();

  /// Watch products filtered by category.
  Stream<List<Product>> watchByCategory(String category) =>
      (select(products)
        ..where((t) => t.isActive.equals(true) & t.category.equals(category)))
          .watch();

  /// Upsert a single product (insert or update on conflict).
  Future<void> upsertProduct(ProductsCompanion product) =>
      into(products).insertOnConflictUpdate(product);

  /// Bulk upsert — used when pulling from Supabase.
  Future<void> upsertAll(List<ProductsCompanion> items) =>
      batch((b) => b.insertAllOnConflictUpdate(products, items));

  /// Toggle product active state
  Future<void> toggleProductActive(String id, bool isActive) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          isActive: Value(isActive),
          updatedAt: Value(DateTime.now().toIso8601String()),
          syncedAt: const Value(null),
        ),
      );

  /// Get all products that need to be pushed to remote Supabase (new or modified)
  Future<List<Product>> getUnsynced() =>
      (select(products)..where((t) => t.syncedAt.isNull())).get();

  /// Mark product as synced with remote
  Future<void> markSynced(String id) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          syncedAt: Value(DateTime.now().toIso8601String()),
        ),
      );

  /// Mark all products with barcodes as unsynced so their barcode field is synced to remote Supabase
  Future<void> markProductsWithBarcodesUnsynced() =>
      (update(products)..where((t) => t.barcode.isNotNull())).write(
        const ProductsCompanion(
          syncedAt: Value(null),
        ),
      );

  /// Delete product locally
  Future<void> deleteProduct(String id) =>
      (delete(products)..where((t) => t.id.equals(id))).go();

  /// Update stock quantity directly
  Future<void> updateStock(String id, int newStock) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          stockQuantity: Value(newStock.clamp(0, 999999)),
          updatedAt: Value(DateTime.now().toIso8601String()),
          syncedAt: const Value(null),
        ),
      );

  /// Increment or decrement stock by delta (e.g. +10 on restock)
  Future<void> adjustStock(String id, int delta) async {
    final prod = await (select(products)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (prod != null) {
      final updated = (prod.stockQuantity + delta).clamp(0, 999999);
      await updateStock(id, updated);
    }
  }

  /// Watch products that are at or below their low-stock threshold
  Stream<List<Product>> watchLowStock() =>
      (select(products)
        ..where((t) => t.isActive.equals(true) & t.stockQuantity.isSmallerOrEqual(t.lowStockThreshold))
        ..orderBy([(t) => OrderingTerm.asc(t.stockQuantity)]))
          .watch();

  /// Find active product by exact barcode or ID match
  Future<Product?> findByBarcode(String barcode) =>
      (select(products)
        ..where((t) =>
            t.isActive.equals(true) &
            (t.barcode.equals(barcode) | t.id.equals(barcode))))
          .getSingleOrNull();

  /// Find product by primary ID (whether active or inactive)
  Future<Product?> findById(String id) =>
      (select(products)..where((t) => t.id.equals(id))).getSingleOrNull();
}

