import 'package:drift/drift.dart';
import '../constants/app_brand.dart';
import '../models/shop_models.dart';
import '../utils/uuid_generator.dart';
import 'app_database.dart';

class MultiShopDao {
  final AppDatabase db;
  static const mainShopId = 'shop-main';

  MultiShopDao(this.db);

  // ── Store Profile (SaaS Branding & Onboarding) ─────────────────────────────

  Future<StoreProfile> getStoreProfile() async {
    try {
      final rows = await db
          .customSelect('SELECT * FROM store_profiles LIMIT 1')
          .get();
      if (rows.isNotEmpty) {
        final r = rows.first;
        return StoreProfile(
          id: r.read<String>('id'),
          businessName: r.read<String>('business_name'),
          themeColorHex: r.read<String>('theme_color_hex'),
          hasWarehouse: r.read<int>('has_warehouse') == 1,
          onboardingCompleted: r.read<int>('onboarding_completed') == 1,
          createdAt: DateTime.tryParse(r.read<String>('created_at')) ?? DateTime.now(),
          updatedAt: DateTime.tryParse(r.read<String>('updated_at')) ?? DateTime.now(),
        );
      }
    } catch (_) {}
    final now = DateTime.now();
    return StoreProfile(
      id: 'default',
      businessName: AppBrand.defaultShopName,
      themeColorHex: '#D97706',
      hasWarehouse: true,
      onboardingCompleted: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> saveStoreProfile(StoreProfile profile) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO store_profiles (
        id, business_name, theme_color_hex, has_warehouse, onboarding_completed, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        profile.id,
        profile.businessName.trim(),
        profile.themeColorHex,
        profile.hasWarehouse ? 1 : 0,
        profile.onboardingCompleted ? 1 : 0,
        profile.createdAt.toIso8601String(),
        profile.updatedAt.toIso8601String(),
      ],
    );
  }

  /// Ensure the default Main Shop exists and seed its inventory from existing products
  Future<void> ensureMainShopInitialized() async {
    final existing = await db.customSelect('SELECT id FROM shops LIMIT 1').get();
    final now = DateTime.now().toIso8601String();

    if (existing.isEmpty) {
      await db.customStatement(
        '''
        INSERT OR IGNORE INTO shops (id, name, location, is_main, is_active, created_at, updated_at, synced_at)
        VALUES (?, ?, ?, 1, 1, ?, ?, NULL)
        ''',
        [mainShopId, AppBrand.defaultShopName, 'Main Location', now, now],
      );
    }

    // Seed any products missing from main shop inventory
    final allProducts = await db.select(db.products).get();
    for (final p in allProducts) {
      final invId = '$mainShopId:${p.id}';
      await db.customStatement(
        '''
        INSERT OR IGNORE INTO shop_inventory (id, shop_id, product_id, stock_quantity, low_stock_threshold, updated_at, synced_at)
        VALUES (?, ?, ?, ?, ?, ?, NULL)
        ''',
        [invId, mainShopId, p.id, p.stockQuantity, p.lowStockThreshold, now],
      );
    }
  }

  // ── Shops ──────────────────────────────────────────────────────────────────

  Future<List<Shop>> getAllShops() async {
    await ensureMainShopInitialized();
    final rows = await db
        .customSelect('SELECT * FROM shops ORDER BY is_main DESC, created_at ASC')
        .get();
    return rows.map(_mapShop).toList();
  }

  Future<Shop?> getShopById(String shopId) async {
    final rows = await db
        .customSelect('SELECT * FROM shops WHERE id = ? LIMIT 1', variables: [Variable.withString(shopId)])
        .get();
    if (rows.isEmpty) return null;
    return _mapShop(rows.first);
  }

  Future<Shop> createShop({
    required String name,
    String? location,
    ShopType shopType = ShopType.shop,
  }) async {
    final id = generateId();
    final now = DateTime.now().toIso8601String();
    await db.customStatement(
      '''
      INSERT INTO shops (id, name, location, shop_type, is_main, is_active, created_at, updated_at, synced_at)
      VALUES (?, ?, ?, ?, 0, 1, ?, ?, NULL)
      ''',
      [id, name.trim(), location?.trim(), shopType.name, now, now],
    );

    // Initialize 0-stock inventory rows for all existing products in this new shop
    final allProducts = await db.select(db.products).get();
    for (final p in allProducts) {
      await db.customStatement(
        '''
        INSERT OR IGNORE INTO shop_inventory (id, shop_id, product_id, stock_quantity, low_stock_threshold, updated_at, synced_at)
        VALUES (?, ?, ?, 0, ?, ?, NULL)
        ''',
        ['$id:${p.id}', id, p.id, p.lowStockThreshold, now],
      );
    }

    return Shop(
      id: id,
      name: name.trim(),
      location: location?.trim(),
      shopType: shopType,
      isMain: false,
      isActive: true,
      createdAt: DateTime.parse(now),
      updatedAt: DateTime.parse(now),
    );
  }

  Future<void> updateShop({
    required String id,
    required String name,
    String? location,
    ShopType? shopType,
    bool? isActive,
  }) async {
    final now = DateTime.now().toIso8601String();
    if (shopType != null) {
      await db.customStatement(
        'UPDATE shops SET name = ?, location = ?, shop_type = ?, updated_at = ?, synced_at = NULL WHERE id = ?',
        [name.trim(), location?.trim(), shopType.name, now, id],
      );
    } else if (isActive != null) {
      await db.customStatement(
        'UPDATE shops SET name = ?, location = ?, is_active = ?, updated_at = ?, synced_at = NULL WHERE id = ?',
        [name.trim(), location?.trim(), isActive ? 1 : 0, now, id],
      );
    } else {
      await db.customStatement(
        'UPDATE shops SET name = ?, location = ?, updated_at = ?, synced_at = NULL WHERE id = ?',
        [name.trim(), location?.trim(), now, id],
      );
    }
  }

  Future<void> upsertShopFromCloud(Shop shop) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO shops (id, name, location, shop_type, is_main, is_active, created_at, updated_at, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        shop.id,
        shop.name,
        shop.location,
        shop.shopType.name,
        shop.isMain ? 1 : 0,
        shop.isActive ? 1 : 0,
        shop.createdAt.toIso8601String(),
        shop.updatedAt.toIso8601String(),
        DateTime.now().toIso8601String(),
      ],
    );
  }

  // ── Shop Inventory ─────────────────────────────────────────────────────────

  Future<List<ShopInventoryItem>> getInventoryForShop(String shopId) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM shop_inventory WHERE shop_id = ?',
          variables: [Variable.withString(shopId)],
        )
        .get();
    return rows.map(_mapInventory).toList();
  }

  Future<List<ShopInventoryItem>> getAllShopInventory() async {
    final rows = await db.customSelect('SELECT * FROM shop_inventory').get();
    return rows.map(_mapInventory).toList();
  }

  Future<int> getProductStockInShop(String shopId, String productId) async {
    final rows = await db
        .customSelect(
          'SELECT stock_quantity FROM shop_inventory WHERE shop_id = ? AND product_id = ? LIMIT 1',
          variables: [Variable.withString(shopId), Variable.withString(productId)],
        )
        .get();
    if (rows.isNotEmpty) {
      return rows.first.read<int>('stock_quantity');
    }
    if (shopId == mainShopId) {
      final prod = await db.productDao.findById(productId);
      return prod?.stockQuantity ?? 0;
    }
    return 0;
  }

  Future<void> setShopStock(
    String shopId,
    String productId,
    int quantity, {
    int? lowStockThreshold,
  }) async {
    final clamped = quantity.clamp(0, 999999);
    final now = DateTime.now().toIso8601String();
    final invId = '$shopId:$productId';

    final existing = await db
        .customSelect(
          'SELECT low_stock_threshold FROM shop_inventory WHERE shop_id = ? AND product_id = ? LIMIT 1',
          variables: [Variable.withString(shopId), Variable.withString(productId)],
        )
        .get();

    final threshold = lowStockThreshold ??
        (existing.isNotEmpty ? existing.first.read<int>('low_stock_threshold') : 5);

    await db.customStatement(
      '''
      INSERT OR REPLACE INTO shop_inventory (id, shop_id, product_id, stock_quantity, low_stock_threshold, updated_at, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, NULL)
      ''',
      [invId, shopId, productId, clamped, threshold, now],
    );

    if (shopId == mainShopId) {
      await db.productDao.updateStock(productId, clamped);
    }
  }

  Future<void> adjustShopStock(String shopId, String productId, int delta) async {
    final current = await getProductStockInShop(shopId, productId);
    await setShopStock(shopId, productId, current + delta);
  }

  Future<void> upsertInventoryFromCloud(ShopInventoryItem item) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO shop_inventory (id, shop_id, product_id, stock_quantity, low_stock_threshold, updated_at, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        item.id,
        item.shopId,
        item.productId,
        item.stockQuantity,
        item.lowStockThreshold,
        item.updatedAt.toIso8601String(),
        DateTime.now().toIso8601String(),
      ],
    );
  }

  // ── Stock Transfers ────────────────────────────────────────────────────────

  Future<List<StockTransfer>> getStockTransfers({TransferStatus? status}) async {
    final rows = status == null
        ? await db.customSelect('SELECT * FROM stock_transfers ORDER BY created_at DESC').get()
        : await db
            .customSelect(
              'SELECT * FROM stock_transfers WHERE status = ? ORDER BY created_at DESC',
              variables: [Variable.withString(status.name)],
            )
            .get();
    return rows.map(_mapTransfer).toList();
  }

  Future<StockTransfer> createTransferRequest({
    required Shop fromShop,
    required Shop toShop,
    required String productId,
    required String productName,
    required int quantity,
    required String requestedById,
    required String requestedByName,
    String? notes,
  }) async {
    final id = generateId();
    final now = DateTime.now().toIso8601String();
    final transferNumber = 'TRF-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    await db.customStatement(
      '''
      INSERT INTO stock_transfers (
        id, transfer_number, from_shop_id, from_shop_name, to_shop_id, to_shop_name,
        product_id, product_name, quantity, status, requested_by_id, requested_by_name,
        approved_by_id, approved_by_name, notes, created_at, updated_at, synced_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, NULL, NULL, ?, ?, ?, NULL)
      ''',
      [
        id,
        transferNumber,
        fromShop.id,
        fromShop.name,
        toShop.id,
        toShop.name,
        productId,
        productName,
        quantity,
        requestedById,
        requestedByName,
        notes?.trim(),
        now,
        now,
      ],
    );

    return StockTransfer(
      id: id,
      transferNumber: transferNumber,
      fromShopId: fromShop.id,
      fromShopName: fromShop.name,
      toShopId: toShop.id,
      toShopName: toShop.name,
      productId: productId,
      productName: productName,
      quantity: quantity,
      status: TransferStatus.pending,
      requestedById: requestedById,
      requestedByName: requestedByName,
      notes: notes?.trim(),
      createdAt: DateTime.parse(now),
      updatedAt: DateTime.parse(now),
    );
  }

  /// Step 1: Approve & Dispatch a pending request (deducts source stock, marks 'dispatched' for shop receipt)
  Future<void> approveTransferRequest({
    required StockTransfer transfer,
    required String approvedById,
    required String approvedByName,
    int? approvedQuantity,
    String? approvalNote,
  }) async {
    final qtyToTransfer = approvedQuantity ?? transfer.quantity;
    if (qtyToTransfer <= 0) {
      throw Exception('Fulfilled quantity must be greater than 0.');
    }

    await db.transaction(() async {
      final sourceStock = await getProductStockInShop(transfer.fromShopId, transfer.productId);
      if (sourceStock < qtyToTransfer) {
        throw Exception(
          'Insufficient stock in ${transfer.fromShopName}: has $sourceStock, trying to dispatch $qtyToTransfer',
        );
      }

      await adjustShopStock(transfer.fromShopId, transfer.productId, -qtyToTransfer);

      final isPartial = qtyToTransfer != transfer.quantity;
      final auditParts = <String>[
        if (transfer.notes != null && transfer.notes!.trim().isNotEmpty) transfer.notes!.trim(),
        if (isPartial)
          'Partial dispatch: requested ${transfer.quantity}, dispatched $qtyToTransfer by $approvedByName',
        if (approvalNote != null && approvalNote.trim().isNotEmpty) approvalNote.trim(),
      ];
      final combinedNotes = auditParts.isEmpty ? null : auditParts.join(' • ');

      final now = DateTime.now().toIso8601String();
      await db.customStatement(
        '''
        UPDATE stock_transfers
        SET quantity = ?, status = 'dispatched', approved_by_id = ?, approved_by_name = ?,
            dispatched_by_id = ?, dispatched_by_name = ?, dispatched_at = ?,
            notes = ?, updated_at = ?, synced_at = NULL
        WHERE id = ?
        ''',
        [
          qtyToTransfer,
          approvedById,
          approvedByName,
          approvedById,
          approvedByName,
          now,
          combinedNotes,
          now,
          transfer.id,
        ],
      );
    });
  }

  /// Step 2: Destination Shop Cashier/Manager confirms receipt (credits destination shop & logs receiver)
  Future<void> confirmDispatchReceipt({
    required StockTransfer transfer,
    required String receivedById,
    required String receivedByName,
    String? receiptNote,
  }) async {
    if (transfer.status != TransferStatus.dispatched) {
      throw Exception('Only in-transit dispatches can be confirmed as received.');
    }

    await db.transaction(() async {
      await adjustShopStock(transfer.toShopId, transfer.productId, transfer.quantity);

      final auditParts = <String>[
        if (transfer.notes != null && transfer.notes!.trim().isNotEmpty) transfer.notes!.trim(),
        if (receiptNote != null && receiptNote.trim().isNotEmpty) 'Receipt: ${receiptNote.trim()}',
      ];
      final combinedNotes = auditParts.isEmpty ? null : auditParts.join(' • ');

      final now = DateTime.now().toIso8601String();
      await db.customStatement(
        '''
        UPDATE stock_transfers
        SET status = 'received', received_by_id = ?, received_by_name = ?, received_at = ?,
            notes = ?, updated_at = ?, synced_at = NULL
        WHERE id = ?
        ''',
        [receivedById, receivedByName, now, combinedNotes, now, transfer.id],
      );
    });
  }

  Future<void> rejectTransferRequest({
    required String transferId,
    required String rejectedById,
    required String rejectedByName,
    String? reason,
  }) async {
    final now = DateTime.now().toIso8601String();
    await db.customStatement(
      '''
      UPDATE stock_transfers
      SET status = 'rejected', approved_by_id = ?, approved_by_name = ?, notes = COALESCE(?, notes), updated_at = ?, synced_at = NULL
      WHERE id = ?
      ''',
      [rejectedById, rejectedByName, reason?.trim(), now, transferId],
    );
  }

  /// Store Owner direct dispatch from Main Store or Shop to destination Shop (2-step: deducts source, awaits receipt)
  Future<StockTransfer> executeDirectTransfer({
    required Shop fromShop,
    required Shop toShop,
    required String productId,
    required String productName,
    required int quantity,
    required String ownerId,
    required String ownerName,
    String? notes,
  }) async {
    if (fromShop.id == toShop.id) {
      throw Exception('Source and destination locations must be different.');
    }
    if (quantity <= 0) {
      throw Exception('Dispatch quantity must be greater than zero.');
    }

    final id = generateId();
    final now = DateTime.now().toIso8601String();
    final transferNumber = 'DSP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final effectiveNote = notes?.trim().isNotEmpty == true ? notes!.trim() : 'Dispatched to ${toShop.name}';

    await db.transaction(() async {
      final sourceStock = await getProductStockInShop(fromShop.id, productId);
      if (sourceStock < quantity) {
        throw Exception(
          'Insufficient stock in ${fromShop.name}: has $sourceStock, trying to dispatch $quantity',
        );
      }

      await adjustShopStock(fromShop.id, productId, -quantity);

      await db.customStatement(
        '''
        INSERT INTO stock_transfers (
          id, transfer_number, from_shop_id, from_shop_name, to_shop_id, to_shop_name,
          product_id, product_name, quantity, status, requested_by_id, requested_by_name,
          approved_by_id, approved_by_name, dispatched_by_id, dispatched_by_name, dispatched_at,
          notes, created_at, updated_at, synced_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'dispatched', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        [
          id,
          transferNumber,
          fromShop.id,
          fromShop.name,
          toShop.id,
          toShop.name,
          productId,
          productName,
          quantity,
          ownerId,
          ownerName,
          ownerId,
          ownerName,
          ownerId,
          ownerName,
          now,
          effectiveNote,
          now,
          now,
        ],
      );
    });

    return StockTransfer(
      id: id,
      transferNumber: transferNumber,
      fromShopId: fromShop.id,
      fromShopName: fromShop.name,
      toShopId: toShop.id,
      toShopName: toShop.name,
      productId: productId,
      productName: productName,
      quantity: quantity,
      status: TransferStatus.dispatched,
      requestedById: ownerId,
      requestedByName: ownerName,
      approvedById: ownerId,
      approvedByName: ownerName,
      dispatchedById: ownerId,
      dispatchedByName: ownerName,
      dispatchedAt: DateTime.parse(now),
      notes: effectiveNote,
      createdAt: DateTime.parse(now),
      updatedAt: DateTime.parse(now),
    );
  }

  Future<void> upsertTransferFromCloud(StockTransfer t) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO stock_transfers (
        id, transfer_number, from_shop_id, from_shop_name, to_shop_id, to_shop_name,
        product_id, product_name, quantity, status, requested_by_id, requested_by_name,
        approved_by_id, approved_by_name, dispatched_by_id, dispatched_by_name, dispatched_at,
        received_by_id, received_by_name, received_at, notes, created_at, updated_at, synced_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        t.id,
        t.transferNumber,
        t.fromShopId,
        t.fromShopName,
        t.toShopId,
        t.toShopName,
        t.productId,
        t.productName,
        t.quantity,
        t.status.name,
        t.requestedById,
        t.requestedByName,
        t.approvedById,
        t.approvedByName,
        t.dispatchedById,
        t.dispatchedByName,
        t.dispatchedAt?.toIso8601String(),
        t.receivedById,
        t.receivedByName,
        t.receivedAt?.toIso8601String(),
        t.notes,
        t.createdAt.toIso8601String(),
        t.updatedAt.toIso8601String(),
        DateTime.now().toIso8601String(),
      ],
    );
  }

  // ── Owner Stock Consumption ────────────────────────────────────────────────

  Future<List<StockConsumption>> getStockConsumptions() async {
    final rows = await db
        .customSelect('SELECT * FROM stock_consumptions ORDER BY created_at DESC')
        .get();
    return rows.map(_mapConsumption).toList();
  }

  Future<StockConsumption> recordStockConsumption({
    required Shop shop,
    required String productId,
    required String productName,
    required int quantity,
    required double unitPrice,
    required String reason,
    required String consumedById,
    required String consumedByName,
    required String authMethod,
    String? notes,
  }) async {
    if (quantity <= 0) {
      throw Exception('Quantity must be greater than zero.');
    }

    final id = generateId();
    final now = DateTime.now().toIso8601String();
    final totalValue = double.parse((unitPrice * quantity).toStringAsFixed(2));

    await db.transaction(() async {
      final currentStock = await getProductStockInShop(shop.id, productId);
      if (currentStock < quantity) {
        throw Exception(
          'Insufficient stock in ${shop.name}: only $currentStock available for $productName',
        );
      }

      await adjustShopStock(shop.id, productId, -quantity);

      await db.customStatement(
        '''
        INSERT INTO stock_consumptions (
          id, shop_id, shop_name, product_id, product_name, quantity,
          unit_price, total_value, reason, consumed_by_id, consumed_by_name,
          auth_method, notes, created_at, synced_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        [
          id,
          shop.id,
          shop.name,
          productId,
          productName,
          quantity,
          unitPrice,
          totalValue,
          reason,
          consumedById,
          consumedByName,
          authMethod,
          notes?.trim(),
          now,
        ],
      );
    });

    return StockConsumption(
      id: id,
      shopId: shop.id,
      shopName: shop.name,
      productId: productId,
      productName: productName,
      quantity: quantity,
      unitPrice: unitPrice,
      totalValue: totalValue,
      reason: reason,
      consumedById: consumedById,
      consumedByName: consumedByName,
      authMethod: authMethod,
      notes: notes?.trim(),
      createdAt: DateTime.parse(now),
    );
  }

  Future<void> upsertConsumptionFromCloud(StockConsumption c) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO stock_consumptions (
        id, shop_id, shop_name, product_id, product_name, quantity,
        unit_price, total_value, reason, consumed_by_id, consumed_by_name,
        auth_method, notes, created_at, synced_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        c.id,
        c.shopId,
        c.shopName,
        c.productId,
        c.productName,
        c.quantity,
        c.unitPrice,
        c.totalValue,
        c.reason,
        c.consumedById,
        c.consumedByName,
        c.authMethod,
        c.notes,
        c.createdAt.toIso8601String(),
        DateTime.now().toIso8601String(),
      ],
    );
  }

  // ── Custom Product Categories ──────────────────────────────────────────────

  Future<List<CustomCategory>> getCustomCategories() async {
    final rows = await db
        .customSelect('SELECT * FROM product_categories ORDER BY created_at ASC')
        .get();
    return rows.map(_mapCategory).toList();
  }

  Future<CustomCategory> addCustomCategory({
    required String label,
    required String emoji,
    String colorHex = '#D97706',
  }) async {
    final cleanLabel = label.trim();
    final slug = cleanLabel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final dbValue = slug.isEmpty ? 'cat_${DateTime.now().millisecondsSinceEpoch}' : slug;
    final id = generateId();
    final now = DateTime.now().toIso8601String();

    await db.customStatement(
      '''
      INSERT OR IGNORE INTO product_categories (id, db_value, label, emoji, color_hex, created_at, updated_at, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, NULL)
      ''',
      [id, dbValue, cleanLabel, emoji, colorHex, now, now],
    );

    final rows = await db
        .customSelect(
          'SELECT * FROM product_categories WHERE db_value = ? LIMIT 1',
          variables: [Variable.withString(dbValue)],
        )
        .get();
    return _mapCategory(rows.first);
  }

  Future<void> upsertCategoryFromCloud(CustomCategory cat) async {
    await db.customStatement(
      '''
      INSERT OR REPLACE INTO product_categories (id, db_value, label, emoji, color_hex, created_at, updated_at, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        cat.id,
        cat.dbValue,
        cat.label,
        cat.emoji,
        cat.colorHex,
        cat.createdAt.toIso8601String(),
        cat.updatedAt.toIso8601String(),
        DateTime.now().toIso8601String(),
      ],
    );
  }

  // ── Orders Shop Tagging ────────────────────────────────────────────────────

  Future<void> setOrderShop(String orderId, String shopId, String shopName) async {
    try {
      await db.customStatement(
        'UPDATE orders SET shop_id = ?, shop_name = ? WHERE id = ?',
        [shopId, shopName, orderId],
      );
    } catch (_) {}
  }

  Future<Map<String, ({String shopId, String shopName})>> getOrderShopMap() async {
    try {
      final rows = await db
          .customSelect('SELECT id, shop_id, shop_name FROM orders WHERE shop_name IS NOT NULL')
          .get();
      return {
        for (final r in rows)
          r.read<String>('id'): (
            shopId: r.readNullable<String>('shop_id') ?? mainShopId,
            shopName: r.read<String>('shop_name'),
          ),
      };
    } catch (_) {
      return {};
    }
  }

  // ── Row Mappers ────────────────────────────────────────────────────────────

  Shop _mapShop(QueryRow row) {
    String? typeStr;
    try {
      typeStr = row.readNullable<String>('shop_type');
    } catch (_) {}
    return Shop(
      id: row.read<String>('id'),
      name: row.read<String>('name'),
      location: row.readNullable<String>('location'),
      shopType: ShopType.fromString(typeStr),
      isMain: row.read<int>('is_main') == 1,
      isActive: row.read<int>('is_active') == 1,
      createdAt: DateTime.tryParse(row.read<String>('created_at')) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(row.read<String>('updated_at')) ?? DateTime.now(),
      syncedAt: row.readNullable<String>('synced_at'),
    );
  }

  ShopInventoryItem _mapInventory(QueryRow row) => ShopInventoryItem(
        id: row.read<String>('id'),
        shopId: row.read<String>('shop_id'),
        productId: row.read<String>('product_id'),
        stockQuantity: row.read<int>('stock_quantity'),
        lowStockThreshold: row.read<int>('low_stock_threshold'),
        updatedAt: DateTime.tryParse(row.read<String>('updated_at')) ?? DateTime.now(),
        syncedAt: row.readNullable<String>('synced_at'),
      );

  StockTransfer _mapTransfer(QueryRow row) {
    String? dispatchedAtStr;
    String? receivedAtStr;
    String? dispatchedById;
    String? dispatchedByName;
    String? receivedById;
    String? receivedByName;
    try {
      dispatchedById = row.readNullable<String>('dispatched_by_id');
      dispatchedByName = row.readNullable<String>('dispatched_by_name');
      dispatchedAtStr = row.readNullable<String>('dispatched_at');
      receivedById = row.readNullable<String>('received_by_id');
      receivedByName = row.readNullable<String>('received_by_name');
      receivedAtStr = row.readNullable<String>('received_at');
    } catch (_) {}

    return StockTransfer(
      id: row.read<String>('id'),
      transferNumber: row.read<String>('transfer_number'),
      fromShopId: row.read<String>('from_shop_id'),
      fromShopName: row.read<String>('from_shop_name'),
      toShopId: row.read<String>('to_shop_id'),
      toShopName: row.read<String>('to_shop_name'),
      productId: row.read<String>('product_id'),
      productName: row.read<String>('product_name'),
      quantity: row.read<int>('quantity'),
      status: TransferStatus.fromString(row.read<String>('status')),
      requestedById: row.read<String>('requested_by_id'),
      requestedByName: row.read<String>('requested_by_name'),
      approvedById: row.readNullable<String>('approved_by_id'),
      approvedByName: row.readNullable<String>('approved_by_name'),
      dispatchedById: dispatchedById,
      dispatchedByName: dispatchedByName,
      dispatchedAt: dispatchedAtStr != null ? DateTime.tryParse(dispatchedAtStr) : null,
      receivedById: receivedById,
      receivedByName: receivedByName,
      receivedAt: receivedAtStr != null ? DateTime.tryParse(receivedAtStr) : null,
      notes: row.readNullable<String>('notes'),
      createdAt: DateTime.tryParse(row.read<String>('created_at')) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(row.read<String>('updated_at')) ?? DateTime.now(),
      syncedAt: row.readNullable<String>('synced_at'),
    );
  }

  StockConsumption _mapConsumption(QueryRow row) => StockConsumption(
        id: row.read<String>('id'),
        shopId: row.read<String>('shop_id'),
        shopName: row.read<String>('shop_name'),
        productId: row.read<String>('product_id'),
        productName: row.read<String>('product_name'),
        quantity: row.read<int>('quantity'),
        unitPrice: row.read<double>('unit_price'),
        totalValue: row.read<double>('total_value'),
        reason: row.read<String>('reason'),
        consumedById: row.read<String>('consumed_by_id'),
        consumedByName: row.read<String>('consumed_by_name'),
        authMethod: row.read<String>('auth_method'),
        notes: row.readNullable<String>('notes'),
        createdAt: DateTime.tryParse(row.read<String>('created_at')) ?? DateTime.now(),
        syncedAt: row.readNullable<String>('synced_at'),
      );

  CustomCategory _mapCategory(QueryRow row) => CustomCategory(
        id: row.read<String>('id'),
        dbValue: row.read<String>('db_value'),
        label: row.read<String>('label'),
        emoji: row.read<String>('emoji'),
        colorHex: row.read<String>('color_hex'),
        createdAt: DateTime.tryParse(row.read<String>('created_at')) ?? DateTime.now(),
        updatedAt: DateTime.tryParse(row.read<String>('updated_at')) ?? DateTime.now(),
        syncedAt: row.readNullable<String>('synced_at'),
      );
}
