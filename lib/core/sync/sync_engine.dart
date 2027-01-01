import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/app_database.dart';
import '../network/network_exception_classifier.dart';
import '../services/crash_logger_service.dart';
import '../utils/uuid_generator.dart';

class SyncResult {
  final int ordersPushed;
  final int ordersPulled;
  final int productsPulled;
  final int productsPushed;
  final bool success;
  final String? errorMessage;

  const SyncResult({
    required this.ordersPushed,
    this.ordersPulled = 0,
    required this.productsPulled,
    this.productsPushed = 0,
    required this.success,
    this.errorMessage,
  });
}

class SyncEngine {
  final AppDatabase db;
  final SupabaseClient client;
  final FlutterSecureStorage _storage;

  static const _pendingDeletesKey = 'pending_deleted_product_ids';

  SyncEngine({
    required this.db,
    required this.client,
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static final _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isValidUuid(String? str) {
    if (str == null) return false;
    return _uuidRegex.hasMatch(str);
  }

  /// Load set of locally deleted product IDs that must not be resurrected by pullProducts
  static Future<Set<String>> getPendingDeletesFromStorage([FlutterSecureStorage storage = const FlutterSecureStorage()]) async {
    try {
      final raw = await storage.read(key: _pendingDeletesKey);
      if (raw == null || raw.isEmpty) return <String>{};
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Stage a deleted product ID in secure storage
  static Future<void> stagePendingDeleteToStorage(String id, [FlutterSecureStorage storage = const FlutterSecureStorage()]) async {
    final current = await getPendingDeletesFromStorage(storage);
    current.add(id);
    await storage.write(key: _pendingDeletesKey, value: jsonEncode(current.toList()));
  }

  /// Remove a deleted product ID once confirmed removed from remote Supabase
  static Future<void> removePendingDeleteFromStorage(String id, [FlutterSecureStorage storage = const FlutterSecureStorage()]) async {
    final current = await getPendingDeletesFromStorage(storage);
    current.remove(id);
    await storage.write(key: _pendingDeletesKey, value: jsonEncode(current.toList()));
  }

  Future<Set<String>> getPendingDeletes() => getPendingDeletesFromStorage(_storage);
  Future<void> stagePendingDelete(String id) => stagePendingDeleteToStorage(id, _storage);
  Future<void> removePendingDelete(String id) => removePendingDeleteFromStorage(id, _storage);

  /// Delete a product locally and sync the deletion to Supabase
  Future<void> deleteProduct(String id) async {
    // 1. Delete locally from SQLite immediately
    await db.productDao.deleteProduct(id);

    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: purely local delete, zero cloud operations
      return;
    }

    // 2. Stage into pending tombstones so pullProducts NEVER resurrects it
    await stagePendingDelete(id);

    // 3. Attempt immediate remote deletion on Supabase strictly scoped to current user
    if (_isValidUuid(id)) {
      try {
        await client.from('products').delete().eq('id', id).eq('user_id', currentUserId);
        await removePendingDelete(id);
      } catch (e) {
        debugPrint('Immediate remote product delete failed (will retry in background): $e');
      }
    } else {
      await removePendingDelete(id);
    }
  }

  /// Flush any pending product deletions to Supabase
  Future<void> flushPendingDeletes() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: zero cloud flush operations
      return;
    }

    final pending = await getPendingDeletes();
    if (pending.isEmpty) return;

    final toRemove = <String>[];
    for (final id in pending) {
      if (_isValidUuid(id)) {
        try {
          await client.from('products').delete().eq('id', id).eq('user_id', currentUserId);
          toRemove.add(id);
        } catch (e) {
          if (NetworkExceptionClassifier.isNetworkException(e)) {
            debugPrint('Network interrupted during flushPendingDeletes, pausing delete flush: $e');
            break;
          }
          debugPrint('Retry deletion of product $id failed: $e');
        }
      } else {
        toRemove.add(id);
      }
    }
    for (final id in toRemove) {
      await removePendingDelete(id);
    }
  }

  static const _barcodesResyncedKey = 'has_resynced_barcodes_v1';

  /// Push locally created or modified products to Supabase
  Future<int> pushUnsyncedProducts() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: products remain strictly local
      return 0;
    }

    // One-time resync: ensure all existing local products with barcodes are pushed to remote Supabase
    try {
      final hasResynced = await _storage.read(key: _barcodesResyncedKey);
      if (hasResynced != 'true') {
        await db.productDao.markProductsWithBarcodesUnsynced();
        await _storage.write(key: _barcodesResyncedKey, value: 'true');
      }
    } catch (_) {}

    final unsynced = await db.productDao.getUnsynced();
    if (unsynced.isEmpty) return 0;

    int pushedCount = 0;
    for (final p in unsynced) {
      if (!_isValidUuid(p.id)) {
        // Skip legacy non-UUID seeded IDs if any
        continue;
      }

      final payload = <String, dynamic>{
        'id': p.id,
        'user_id': currentUserId,
        'name': p.name,
        'category': p.category,
        'price': p.price,
        'image_url': p.imageUrl,
        'is_active': p.isActive,
        'created_at': p.createdAt,
        'updated_at': p.updatedAt,
        'stock_quantity': p.stockQuantity,
        'low_stock_threshold': p.lowStockThreshold,
        if (p.barcode != null && p.barcode!.trim().isNotEmpty) 'barcode': p.barcode!.trim(),
      };

      bool markAsSynced = true;

      try {
        await client.from('products').upsert(Map<String, dynamic>.from(payload));
      } catch (e) {
        if (NetworkExceptionClassifier.isNetworkException(e)) {
          debugPrint('Network interrupted during pushUnsyncedProducts, pausing push loop: $e');
          break;
        }
        final errStr = e.toString().toLowerCase();
        debugPrint('Upsert failed for product ${p.name}: $e');

        // Case A: Remote schema lacks barcode or stock columns
        if (errStr.contains('barcode') || errStr.contains('stock_quantity') || errStr.contains('low_stock_threshold')) {
          final stripped = Map<String, dynamic>.from(payload)
            ..remove('barcode')
            ..remove('stock_quantity')
            ..remove('low_stock_threshold');
          try {
            await client.from('products').upsert(stripped);
            if (payload.containsKey('barcode')) {
              markAsSynced = false;
              CrashLoggerService.logWarning(
                'Supabase products table missing "barcode" column. Run: ALTER TABLE public.products ADD COLUMN IF NOT EXISTS barcode TEXT;',
                category: ErrorCategory.network,
                context: {'product_id': p.id},
              );
            }
          } catch (e2) {
            debugPrint('Retry without optional stock/barcode failed for ${p.id}: $e2');
            markAsSynced = false;
          }
        } else {
          debugPrint('Product upsert failed: $e');
          markAsSynced = false;
        }
      }

      if (markAsSynced) {
        await db.productDao.markSynced(p.id);
      }
      pushedCount++;
    }

    return pushedCount;
  }

  /// Push local unsynced orders to Supabase
  Future<int> pushUnsyncedOrders() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: orders remain strictly local
      return 0;
    }

    final unsynced = await db.orderDao.getUnsynced();
    if (unsynced.isEmpty) return 0;

    // Build a map of product names to valid remote UUIDs to resolve legacy seed IDs
    final allProducts = await db.productDao.watchAllIncludingInactive().first;
    final nameToUuidMap = <String, String>{};
    for (final p in allProducts) {
      if (_isValidUuid(p.id)) {
        nameToUuidMap[p.name.toLowerCase().trim()] = p.id;
      }
    }

    int pushedCount = 0;
    for (final order in unsynced) {
      final items = await db.orderDao.getItemsFor(order.id);

      final orderShopRows = await db
          .customSelect('SELECT shop_id, shop_name FROM orders WHERE id = ? LIMIT 1',
              variables: [Variable.withString(order.id)])
          .get();
      final orderShopId = orderShopRows.isNotEmpty ? orderShopRows.first.readNullable<String>('shop_id') : null;
      final orderShopName = orderShopRows.isNotEmpty ? orderShopRows.first.readNullable<String>('shop_name') : null;

      final orderPayload = <String, dynamic>{
        'id': order.id,
        'user_id': currentUserId,
        'order_number': order.orderNumber,
        'customer_name': order.customerName,
        'subtotal': order.subtotal,
        'tax_amount': order.taxAmount,
        'total': order.total,
        'payment_method': order.paymentMethod,
        'status': order.status,
        'created_at': order.createdAt,
        'synced_at': DateTime.now().toIso8601String(),
        'cashier_id': order.cashierId,
        'cashier_name': order.cashierName,
        'shop_id': ?orderShopId,
        'shop_name': ?orderShopName,
      };

      final itemsPayload = items.map((item) {
        String? sanitizedProductId;
        if (_isValidUuid(item.productId)) {
          sanitizedProductId = item.productId;
        } else {
          // Resolve real UUID by product name or pass null if not a valid UUID
          sanitizedProductId = nameToUuidMap[item.productName.toLowerCase().trim()];
        }

        return {
          'id': item.id,
          'order_id': item.orderId,
          'product_id': sanitizedProductId,
          'product_name': item.productName,
          'unit_price': item.unitPrice,
          'quantity': item.quantity,
          'line_total': item.lineTotal,
        };
      }).toList();

      // Upsert order first, then its line items
      bool orderSuccess = false;
      bool networkInterrupted = false;
      var currentOrderPayload = Map<String, dynamic>.from(orderPayload);

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          await client.from('orders').upsert(currentOrderPayload);
          orderSuccess = true;
          break;
        } catch (e) {
          if (NetworkExceptionClassifier.isNetworkException(e)) {
            debugPrint('Network interrupted during pushUnsyncedOrders, pausing order push loop: $e');
            networkInterrupted = true;
            break;
          }

          if (e is PostgrestException &&
              e.code == '23505' &&
              e.message.contains('orders_order_number_key')) {
            final newOrderNumber = generateOrderNumber();
            debugPrint(
              'Order number collision (${currentOrderPayload['order_number']}), regenerating as $newOrderNumber',
            );
            await db.orderDao.updateOrderNumber(order.id, newOrderNumber);
            currentOrderPayload['order_number'] = newOrderNumber;
            continue;
          }

          if (e is PostgrestException &&
              (e.code == 'PGRST204' || e.message.contains('cashier_') || e.message.contains('shop_')) &&
              (currentOrderPayload.containsKey('cashier_id') || currentOrderPayload.containsKey('shop_id'))) {
            // Fallback: If remote schema does not yet have optional cashier/shop columns,
            // retry upsert without them while keeping user_id intact.
            debugPrint('Remote schema error on optional columns, upserting base order: $e');
            currentOrderPayload = Map<String, dynamic>.from(currentOrderPayload)
              ..remove('cashier_id')
              ..remove('cashier_name')
              ..remove('shop_id')
              ..remove('shop_name');
            continue;
          }

          debugPrint('Order upsert failed: $e');
          break;
        }
      }

      if (networkInterrupted) break;

      if (orderSuccess && itemsPayload.isNotEmpty) {
        try {
          await client.from('order_items').upsert(itemsPayload);
        } catch (e) {
          if (NetworkExceptionClassifier.isNetworkException(e)) {
            debugPrint('Network interrupted during order_items push: $e');
            break;
          }
          debugPrint('Order items upsert failed: $e');
        }
      }

      if (orderSuccess) {
        // Mark as synced locally
        await db.orderDao.markSynced(order.id);
        pushedCount++;
      }
    }

    return pushedCount;
  }

  /// Pull product updates from Supabase to local SQLite, carefully preserving local data
  Future<int> pullProducts() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: zero remote products pulled
      return 0;
    }

    dynamic response;
    try {
      response = await client
          .from('products')
          .select()
          .eq('user_id', currentUserId)
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      if (NetworkExceptionClassifier.isNetworkException(e)) {
        rethrow;
      }
      debugPrint('Failed to pull user-scoped products: $e');
      return 0;
    }

    final remoteList = response as List<dynamic>;
    if (remoteList.isEmpty) return 0;

    // Load locally pending deleted product IDs to prevent resurrection
    final pendingDeletes = await getPendingDeletes();

    // Load existing local products to avoid overwriting pending local edits or wiping stock
    final localList = await db.productDao.watchAllIncludingInactive().first;
    final localMap = {for (final p in localList) p.id: p};

    final companions = <ProductsCompanion>[];

    for (final p in remoteList) {
      final map = p as Map<String, dynamic>;
      final id = map['id'] as String;

      // If this product was deleted locally, NEVER resurrect it!
      if (pendingDeletes.contains(id)) {
        continue;
      }

      final existing = localMap[id];

      // If this product has pending local edits (syncedAt is null), do NOT overwrite local data!
      if (existing != null && existing.syncedAt == null) {
        continue;
      }

      final rawActive = map['is_active'];
      final isActive = rawActive == true || rawActive == 1 || rawActive == null;

      // Preserve local stock if remote doesn't have stock_quantity column or returns null
      final remoteStock = (map['stock_quantity'] as num?)?.toInt();
      final effectiveStock = remoteStock ?? existing?.stockQuantity ?? 25;

      final remoteThreshold = (map['low_stock_threshold'] as num?)?.toInt();
      final effectiveThreshold = remoteThreshold ?? existing?.lowStockThreshold ?? 5;

      // Preserve local image path if remote image_url is null
      final remoteImage = map['image_url'] as String?;
      final effectiveImage = remoteImage ?? existing?.imageUrl;

      // Preserve local barcode if remote barcode is null
      final remoteBarcode = map['barcode'] as String?;
      final effectiveBarcode = remoteBarcode ?? existing?.barcode;

      companions.add(ProductsCompanion(
        id: Value(id),
        name: Value(map['name'] as String),
        category: Value(map['category'] as String),
        price: Value((map['price'] as num).toDouble()),
        imageUrl: Value(effectiveImage),
        stockQuantity: Value(effectiveStock),
        lowStockThreshold: Value(effectiveThreshold),
        barcode: Value(effectiveBarcode),
        isActive: Value(isActive),
        createdAt: Value(map['created_at']?.toString() ?? existing?.createdAt ?? DateTime.now().toIso8601String()),
        updatedAt: Value(map['updated_at']?.toString() ?? existing?.updatedAt ?? DateTime.now().toIso8601String()),
        syncedAt: Value(DateTime.now().toIso8601String()),
      ));
    }

    if (companions.isNotEmpty) {
      await db.productDao.upsertAll(companions);
    }

    return companions.length;
  }

  /// Pull remote orders and their line items from Supabase into local SQLite
  Future<int> pullOrders() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      // Unlinked account: zero remote orders pulled
      return 0;
    }

    dynamic response;
    try {
      response = await client
          .from('orders')
          .select('*, order_items(*)')
          .eq('user_id', currentUserId)
          .timeout(const Duration(seconds: 25));
    } catch (e) {
      if (NetworkExceptionClassifier.isNetworkException(e)) {
        rethrow;
      }
      debugPrint('Failed to pull user-scoped orders: $e');
      return 0;
    }

    final remoteList = response as List<dynamic>;
    if (remoteList.isEmpty) return 0;

    // Load existing local orders (including pending open tabs) to protect unsynced local changes
    final localOrders = await db.orderDao.getAllOrdersIncludingPending();
    final localMap = {for (final o in localOrders) o.id: o};

    final orderCompanions = <OrdersCompanion>[];
    final itemCompanions = <OrderItemsCompanion>[];

    for (final raw in remoteList) {
      final orderMap = raw as Map<String, dynamic>;
      final orderId = orderMap['id']?.toString() ?? '';
      if (orderId.isEmpty) continue;

      final existingLocal = localMap[orderId];
      // If order exists locally and is not synced yet, preserve local state
      if (existingLocal != null && existingLocal.syncedAt == null) {
        continue;
      }

      orderCompanions.add(OrdersCompanion(
        id: Value(orderId),
        orderNumber: Value(orderMap['order_number']?.toString() ?? 'ORD-$orderId'),
        customerName: Value(orderMap['customer_name'] as String?),
        subtotal: Value((orderMap['subtotal'] as num?)?.toDouble() ?? 0.0),
        taxAmount: Value((orderMap['tax_amount'] as num?)?.toDouble() ?? 0.0),
        total: Value((orderMap['total'] as num?)?.toDouble() ?? 0.0),
        paymentMethod: Value(orderMap['payment_method']?.toString() ?? 'cash'),
        status: Value(orderMap['status']?.toString() ?? 'paid'),
        createdAt: Value(orderMap['created_at']?.toString() ?? DateTime.now().toIso8601String()),
        syncedAt: Value(orderMap['synced_at']?.toString() ?? DateTime.now().toIso8601String()),
        cashierId: Value(orderMap['cashier_id'] as String?),
        cashierName: Value(orderMap['cashier_name'] as String?),
      ));

      final remoteShopId = orderMap['shop_id'] as String?;
      final remoteShopName = orderMap['shop_name'] as String?;
      if (remoteShopId != null && remoteShopName != null) {
        try {
          await db.customStatement(
            'UPDATE orders SET shop_id = ?, shop_name = ? WHERE id = ?',
            [remoteShopId, remoteShopName, orderId],
          );
        } catch (_) {}
      }

      final rawItems = orderMap['order_items'] as List<dynamic>? ?? [];
      for (final rawItem in rawItems) {
        final itemMap = rawItem as Map<String, dynamic>;
        final itemId = itemMap['id']?.toString() ?? '';
        if (itemId.isEmpty) continue;

        itemCompanions.add(OrderItemsCompanion(
          id: Value(itemId),
          orderId: Value(orderId),
          productId: Value(itemMap['product_id'] as String?),
          productName: Value(itemMap['product_name']?.toString() ?? 'Product'),
          unitPrice: Value((itemMap['unit_price'] as num?)?.toDouble() ?? 0.0),
          quantity: Value((itemMap['quantity'] as num?)?.toInt() ?? 1),
          lineTotal: Value((itemMap['line_total'] as num?)?.toDouble() ?? 0.0),
        ));
      }
    }

    if (orderCompanions.isNotEmpty) {
      await db.orderDao.upsertRemoteOrders(
        remoteOrders: orderCompanions,
        remoteItems: itemCompanions,
      );
    }

    return orderCompanions.length;
  }

  /// Orchestrate complete bidirectional sync:
  /// 1. Push unsynced local products to Supabase
  /// 2. Pull remote products and merge without overwriting local stock/pending changes
  /// 3. Push unsynced local orders to Supabase
  /// 4. Pull remote orders and order items to restore past history on fresh install
  Future<SyncResult> syncAll() async {
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId == null) {
      debugPrint('SyncEngine: Cloud sync skipped because account is not linked to Supabase.');
      return const SyncResult(
        ordersPushed: 0,
        ordersPulled: 0,
        productsPulled: 0,
        productsPushed: 0,
        success: true,
      );
    }

    try {
      // 0. Flush any pending deletions first so remote DB is cleaned up
      await flushPendingDeletes();
      // 1. Push local products first so remote database is up to date
      final productsPushed = await pushUnsyncedProducts();
      // 2. Pull remote products and safely merge
      final productsPulled = await pullProducts();
      // 3. Push unsynced orders with sanitized UUIDs
      final ordersPushed = await pushUnsyncedOrders();
      // 4. Pull remote orders and line items
      final ordersPulled = await pullOrders();

      return SyncResult(
        ordersPushed: ordersPushed,
        ordersPulled: ordersPulled,
        productsPulled: productsPulled,
        productsPushed: productsPushed,
        success: true,
      );
    } catch (e, stack) {
      debugPrint('SyncEngine error: $e\n$stack');

      final isNetwork = NetworkExceptionClassifier.isNetworkException(e);

      if (isNetwork) {
        CrashLoggerService.logInfo(
          'SyncEngine network paused: $e',
          category: ErrorCategory.network,
          context: {'action': 'syncAll'},
        );
      } else {
        CrashLoggerService.logError(
          e,
          stackTrace: stack,
          category: ErrorCategory.code,
          reason: 'SyncEngine failed during synchronization',
          context: {'action': 'syncAll'},
        );
      }

      return SyncResult(
        ordersPushed: 0,
        ordersPulled: 0,
        productsPulled: 0,
        productsPushed: 0,
        success: false,
        errorMessage: isNetwork
            ? NetworkExceptionClassifier.getCalmUserMessage(e)
            : e.toString(),
      );
    }
  }
}
