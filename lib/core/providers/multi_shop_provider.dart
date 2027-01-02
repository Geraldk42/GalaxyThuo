import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_categories.dart';
import '../database/multi_shop_dao.dart';
import '../models/shop_models.dart';
import '../security/auth_state_provider.dart';
import '../theme/app_colors.dart';
import '../../features/sell/data/providers/database_provider.dart';

final multiShopDaoProvider = Provider<MultiShopDao>((ref) {
  final db = ref.watch(databaseProvider);
  return MultiShopDao(db);
});

/// Bump this counter whenever shops, inventory, transfers, consumptions, or categories change locally.
final multiShopRefreshProvider = StateProvider<int>((ref) => 0);

void invalidateMultiShop(WidgetRef ref) {
  ref.read(multiShopRefreshProvider.notifier).state++;
}

final storeProfileProvider = FutureProvider<StoreProfile>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  final profile = await dao.getStoreProfile();
  AppColors.applyBrandColorHex(profile.themeColorHex);
  return profile;
});

final shopsProvider = FutureProvider<List<Shop>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  return dao.getAllShops();
});

/// Retail shops only (excludes warehouse-only locations for POS selling)
final retailShopsProvider = Provider<List<Shop>>((ref) {
  final shops = ref.watch(shopsProvider).value ?? [];
  final retail = shops.where((s) => !s.isWarehouse).toList();
  return retail.isNotEmpty ? retail : shops;
});

final warehousesProvider = Provider<List<Shop>>((ref) {
  final shops = ref.watch(shopsProvider).value ?? [];
  return shops.where((s) => s.isWarehouse).toList();
});

/// Selected shop ID for Store Owner (Cashiers are locked to their assigned shopId).
final ownerSelectedShopIdProvider = StateProvider<String>(
  (ref) => MultiShopDao.mainShopId,
);

/// Effective active shop ID for the current operator.
final activeShopIdProvider = Provider<String>((ref) {
  final staff = ref.watch(currentStaffProvider);
  if (staff.isCashier && staff.shopId != null && staff.shopId!.isNotEmpty) {
    return staff.shopId!;
  }
  return ref.watch(ownerSelectedShopIdProvider);
});

final activeShopProvider = Provider<Shop?>((ref) {
  final activeId = ref.watch(activeShopIdProvider);
  final shops = ref.watch(shopsProvider).value ?? [];
  return shops.where((s) => s.id == activeId).firstOrNull ?? shops.firstOrNull;
});

final allShopInventoryProvider = FutureProvider<List<ShopInventoryItem>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  await dao.ensureMainShopInitialized();
  return dao.getAllShopInventory();
});

final activeShopInventoryMapProvider = Provider<Map<String, ShopInventoryItem>>((ref) {
  final activeShopId = ref.watch(activeShopIdProvider);
  final all = ref.watch(allShopInventoryProvider).value ?? [];
  return {
    for (final item in all)
      if (item.shopId == activeShopId) item.productId: item,
  };
});

final stockTransfersProvider = FutureProvider<List<StockTransfer>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  return dao.getStockTransfers();
});

final pendingTransfersCountProvider = Provider<int>((ref) {
  final transfers = ref.watch(stockTransfersProvider).value ?? [];
  return transfers.where((t) => t.status == TransferStatus.pending).length;
});

final inTransitCountProvider = Provider<int>((ref) {
  final transfers = ref.watch(stockTransfersProvider).value ?? [];
  return transfers.where((t) => t.status == TransferStatus.dispatched).length;
});

final stockConsumptionsProvider = FutureProvider<List<StockConsumption>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  return dao.getStockConsumptions();
});

final orderShopMapProvider =
    FutureProvider<Map<String, ({String shopId, String shopName})>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  return dao.getOrderShopMap();
});

final customCategoriesProvider = FutureProvider<List<CustomCategory>>((ref) async {
  ref.watch(multiShopRefreshProvider);
  final dao = ref.watch(multiShopDaoProvider);
  final cats = await dao.getCustomCategories();
  AppCategories.registerCustomCategories(cats.map(_toMeta));
  return cats;
});

final allCategoriesMetaProvider = Provider<List<AppCategoryMeta>>((ref) {
  final custom = ref.watch(customCategoriesProvider).value ?? [];
  final metas = custom.map(_toMeta).toList();
  AppCategories.registerCustomCategories(metas);
  return [...AppCategories.all, ...metas];
});

AppCategoryMeta _toMeta(CustomCategory c) {
  final parsedColor = _parseHexColor(c.colorHex);
  return AppCategoryMeta(
    dbValue: c.dbValue,
    label: c.label,
    shortLabel: c.label.length > 10 ? c.label.substring(0, 10) : c.label,
    emoji: c.emoji,
    lightBg: parsedColor.withValues(alpha: 0.14),
    darkBg: parsedColor.withValues(alpha: 0.22),
    chartColor: parsedColor,
  );
}

Color _parseHexColor(String hex) {
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return const Color(0xFFD97706);
}

/// Controller for Multi-Shop, Stock Transfers, Owner Consumption, and Custom Categories
class MultiShopController {
  final Ref _ref;
  MultiShopController(this._ref);

  MultiShopDao get _dao => _ref.read(multiShopDaoProvider);

  void _refresh() {
    _ref.read(multiShopRefreshProvider.notifier).state++;
  }

  SupabaseClient? _tryClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<StoreProfile> saveStoreProfile({
    required String businessName,
    required String themeColorHex,
    required bool hasWarehouse,
    bool onboardingCompleted = true,
  }) async {
    final existing = await _dao.getStoreProfile();
    final now = DateTime.now();
    final updated = existing.copyWith(
      businessName: businessName.trim(),
      themeColorHex: themeColorHex,
      hasWarehouse: hasWarehouse,
      onboardingCompleted: onboardingCompleted,
      updatedAt: now,
    );
    await _dao.saveStoreProfile(updated);
    AppColors.applyBrandColorHex(themeColorHex);
    _refresh();
    unawaited(_syncStoreProfileToCloud(updated));
    return updated;
  }

  Future<void> _syncStoreProfileToCloud(StoreProfile profile) async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client.from('store_profiles').upsert({
        'user_id': userId,
        'business_name': profile.businessName,
        'theme_color_hex': profile.themeColorHex,
        'has_warehouse': profile.hasWarehouse,
        'onboarding_completed': profile.onboardingCompleted,
        'created_at': profile.createdAt.toIso8601String(),
        'updated_at': profile.updatedAt.toIso8601String(),
      }, onConflict: 'user_id');
    } catch (_) {}
  }

  Future<void> pullStoreProfileFromCloud() async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      final row = await client
          .from('store_profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (row != null) {
        final remote = StoreProfile(
          id: 'default',
          businessName: row['business_name'] as String? ?? 'DukaFlow Store',
          themeColorHex: row['theme_color_hex'] as String? ?? '#D97706',
          hasWarehouse: row['has_warehouse'] as bool? ?? true,
          onboardingCompleted: row['onboarding_completed'] as bool? ?? true,
          createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
          updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ?? DateTime.now(),
        );
        await _dao.saveStoreProfile(remote);
        AppColors.applyBrandColorHex(remote.themeColorHex);
        _refresh();
      }
    } catch (_) {}
  }

  Future<Shop> createShop({
    required String name,
    String? location,
    ShopType shopType = ShopType.shop,
  }) async {
    final shop = await _dao.createShop(name: name, location: location, shopType: shopType);
    _refresh();
    unawaited(_syncShopToCloud(shop));
    return shop;
  }

  Future<void> renameShop({
    required String id,
    required String name,
    String? location,
    ShopType? shopType,
  }) async {
    await _dao.updateShop(id: id, name: name, location: location, shopType: shopType);
    _refresh();
    final updated = await _dao.getShopById(id);
    if (updated != null) unawaited(_syncShopToCloud(updated));
  }

  Future<StockTransfer> requestTransfer({
    required Shop fromShop,
    required Shop toShop,
    required String productId,
    required String productName,
    required int quantity,
    String? notes,
  }) async {
    final staff = _ref.read(currentStaffProvider);
    final transfer = await _dao.createTransferRequest(
      fromShop: fromShop,
      toShop: toShop,
      productId: productId,
      productName: productName,
      quantity: quantity,
      requestedById: staff.id,
      requestedByName: staff.name,
      notes: notes,
    );
    _refresh();
    unawaited(_syncTransferToCloud(transfer));
    return transfer;
  }

  Future<void> approveTransfer(
    StockTransfer transfer, {
    int? approvedQuantity,
    String? approvalNote,
  }) async {
    final owner = _ref.read(currentStaffProvider);
    await _dao.approveTransferRequest(
      transfer: transfer,
      approvedById: owner.id,
      approvedByName: owner.name,
      approvedQuantity: approvedQuantity,
      approvalNote: approvalNote,
    );
    _refresh();
    unawaited(syncMultiShopToCloud());
  }

  Future<void> confirmReceipt(
    StockTransfer transfer, {
    String? receiptNote,
  }) async {
    final receiver = _ref.read(currentStaffProvider);
    await _dao.confirmDispatchReceipt(
      transfer: transfer,
      receivedById: receiver.id,
      receivedByName: receiver.name,
      receiptNote: receiptNote,
    );
    _refresh();
    unawaited(syncMultiShopToCloud());
  }

  Future<void> rejectTransfer(StockTransfer transfer, {String? reason}) async {
    final owner = _ref.read(currentStaffProvider);
    await _dao.rejectTransferRequest(
      transferId: transfer.id,
      rejectedById: owner.id,
      rejectedByName: owner.name,
      reason: reason,
    );
    _refresh();
    unawaited(syncMultiShopToCloud());
  }

  Future<List<StockTransfer>> requestMultipleTransfers({
    required Shop fromShop,
    required Shop toShop,
    required List<({String productId, String productName, int quantity})> items,
    String? notes,
  }) async {
    final staff = _ref.read(currentStaffProvider);
    final results = <StockTransfer>[];
    for (final item in items) {
      final transfer = await _dao.createTransferRequest(
        fromShop: fromShop,
        toShop: toShop,
        productId: item.productId,
        productName: item.productName,
        quantity: item.quantity,
        requestedById: staff.id,
        requestedByName: staff.name,
        notes: notes,
      );
      results.add(transfer);
      unawaited(_syncTransferToCloud(transfer));
    }
    _refresh();
    return results;
  }

  Future<StockTransfer> directTransfer({
    required Shop fromShop,
    required Shop toShop,
    required String productId,
    required String productName,
    required int quantity,
    String? notes,
  }) async {
    final owner = _ref.read(currentStaffProvider);
    final transfer = await _dao.executeDirectTransfer(
      fromShop: fromShop,
      toShop: toShop,
      productId: productId,
      productName: productName,
      quantity: quantity,
      ownerId: owner.id,
      ownerName: owner.name,
      notes: notes,
    );
    _refresh();
    unawaited(syncMultiShopToCloud());
    return transfer;
  }

  Future<List<StockTransfer>> directTransferMultiple({
    required Shop fromShop,
    required Shop toShop,
    required List<({String productId, String productName, int quantity})> items,
    String? notes,
  }) async {
    final owner = _ref.read(currentStaffProvider);
    final results = <StockTransfer>[];
    for (final item in items) {
      final transfer = await _dao.executeDirectTransfer(
        fromShop: fromShop,
        toShop: toShop,
        productId: item.productId,
        productName: item.productName,
        quantity: item.quantity,
        ownerId: owner.id,
        ownerName: owner.name,
        notes: notes,
      );
      results.add(transfer);
    }
    _refresh();
    unawaited(syncMultiShopToCloud());
    return results;
  }

  Future<StockConsumption> recordConsumption({
    required Shop shop,
    required String productId,
    required String productName,
    required int quantity,
    required double unitPrice,
    required String reason,
    required String authMethod,
    String? notes,
  }) async {
    final owner = _ref.read(currentStaffProvider);
    final record = await _dao.recordStockConsumption(
      shop: shop,
      productId: productId,
      productName: productName,
      quantity: quantity,
      unitPrice: unitPrice,
      reason: reason,
      consumedById: owner.id,
      consumedByName: owner.name,
      authMethod: authMethod,
      notes: notes,
    );
    _refresh();
    unawaited(_syncConsumptionToCloud(record));
    unawaited(syncMultiShopToCloud());
    return record;
  }

  Future<CustomCategory> addCustomCategory({
    required String label,
    required String emoji,
  }) async {
    final cat = await _dao.addCustomCategory(label: label, emoji: emoji);
    _refresh();
    unawaited(_syncCategoryToCloud(cat));
    return cat;
  }

  Future<void> _syncShopToCloud(Shop shop) async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client.from('shops').upsert({
        'id': shop.id,
        'user_id': userId,
        'name': shop.name,
        'location': shop.location,
        'shop_type': shop.shopType.name,
        'is_main': shop.isMain,
        'is_active': shop.isActive,
        'created_at': shop.createdAt.toIso8601String(),
        'updated_at': shop.updatedAt.toIso8601String(),
      }, onConflict: 'user_id,id');
    } catch (_) {}
  }

  Future<void> _syncTransferToCloud(StockTransfer t) async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client.from('stock_transfers').upsert({
        'id': t.id,
        'user_id': userId,
        'transfer_number': t.transferNumber,
        'from_shop_id': t.fromShopId,
        'from_shop_name': t.fromShopName,
        'to_shop_id': t.toShopId,
        'to_shop_name': t.toShopName,
        'product_id': t.productId,
        'product_name': t.productName,
        'quantity': t.quantity,
        'status': t.status.name,
        'requested_by_id': t.requestedById,
        'requested_by_name': t.requestedByName,
        'approved_by_id': t.approvedById,
        'approved_by_name': t.approvedByName,
        'dispatched_by_id': t.dispatchedById,
        'dispatched_by_name': t.dispatchedByName,
        'dispatched_at': t.dispatchedAt?.toIso8601String(),
        'received_by_id': t.receivedById,
        'received_by_name': t.receivedByName,
        'received_at': t.receivedAt?.toIso8601String(),
        'notes': t.notes,
        'created_at': t.createdAt.toIso8601String(),
        'updated_at': t.updatedAt.toIso8601String(),
      }, onConflict: 'user_id,id');
    } catch (_) {}
  }

  Future<void> _syncConsumptionToCloud(StockConsumption c) async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client.from('stock_consumptions').upsert({
        'id': c.id,
        'user_id': userId,
        'shop_id': c.shopId,
        'shop_name': c.shopName,
        'product_id': c.productId,
        'product_name': c.productName,
        'quantity': c.quantity,
        'unit_price': c.unitPrice,
        'total_value': c.totalValue,
        'reason': c.reason,
        'consumed_by_id': c.consumedById,
        'consumed_by_name': c.consumedByName,
        'auth_method': c.authMethod,
        'notes': c.notes,
        'created_at': c.createdAt.toIso8601String(),
      }, onConflict: 'user_id,id');
    } catch (_) {}
  }

  Future<void> _syncCategoryToCloud(CustomCategory cat) async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;
    try {
      await client.from('product_categories').upsert({
        'id': cat.id,
        'user_id': userId,
        'db_value': cat.dbValue,
        'label': cat.label,
        'emoji': cat.emoji,
        'color_hex': cat.colorHex,
        'created_at': cat.createdAt.toIso8601String(),
        'updated_at': cat.updatedAt.toIso8601String(),
      }, onConflict: 'user_id,id');
    } catch (_) {}
  }

  Future<void> syncMultiShopToCloud() async {
    final client = _tryClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    try {
      // Push local shops & inventory
      final shops = await _dao.getAllShops();
      for (final s in shops) {
        await _syncShopToCloud(s);
      }

      final inv = await _dao.getAllShopInventory();
      for (final item in inv) {
        await client.from('shop_inventory').upsert({
          'id': item.id,
          'user_id': userId,
          'shop_id': item.shopId,
          'product_id': item.productId,
          'stock_quantity': item.stockQuantity,
          'low_stock_threshold': item.lowStockThreshold,
          'updated_at': item.updatedAt.toIso8601String(),
        }, onConflict: 'user_id,id');
      }

      final transfers = await _dao.getStockTransfers();
      for (final t in transfers) {
        await _syncTransferToCloud(t);
      }

      final consumptions = await _dao.getStockConsumptions();
      for (final c in consumptions) {
        await _syncConsumptionToCloud(c);
      }

      final cats = await _dao.getCustomCategories();
      for (final c in cats) {
        await _syncCategoryToCloud(c);
      }
    } catch (_) {}
  }
}

final multiShopControllerProvider = Provider<MultiShopController>((ref) {
  return MultiShopController(ref);
});
