import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_categories.dart';
import '../../../../core/database/app_database.dart';
import '../../../orders/data/providers/orders_provider.dart';
import '../../../sell/data/providers/database_provider.dart';

enum DateRangeFilter { today, thisWeek, thisMonth, allTime, customDate }

extension DateRangeFilterExt on DateRangeFilter {
  String get label => switch (this) {
        DateRangeFilter.today => 'Today',
        DateRangeFilter.thisWeek => 'This Week',
        DateRangeFilter.thisMonth => 'This Month',
        DateRangeFilter.allTime => 'All Time',
        DateRangeFilter.customDate => 'Specific Date',
      };
}

final reportsDateRangeProvider = StateProvider<DateRangeFilter>((ref) {
  return DateRangeFilter.today;
});

final reportsCustomDateProvider = StateProvider<DateTime>((ref) {
  return DateTime.now();
});

final allOrderItemsProvider = StreamProvider<List<OrderItem>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.orderDao.watchAllItems();
});

final allDbProductsProvider = StreamProvider<List<Product>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.productDao.watchAll();
});

class TopProductItem {
  final String name;
  final int quantity;
  final double totalRevenue;
  final String category;

  const TopProductItem({
    required this.name,
    required this.quantity,
    required this.totalRevenue,
    required this.category,
  });
}

class CashierShiftSummary {
  final String cashierName;
  final int orderCount;
  final double totalRevenue;

  const CashierShiftSummary({
    required this.cashierName,
    required this.orderCount,
    required this.totalRevenue,
  });
}

class ReportSummary {
  final double totalRevenue;
  final int totalOrders;
  final double averageOrderValue;
  final int totalItemsSold;
  final double cashTotal;
  final double mpesaTotal;
  final double cardTotal;
  final Map<String, double> categoryTotals;
  final List<TopProductItem> topProducts;
  final int openTabsCount;
  final double openTabsTotal;
  final int voidedCount;
  final double voidedTotal;
  final List<CashierShiftSummary> cashierSummaries;

  const ReportSummary({
    required this.totalRevenue,
    required this.totalOrders,
    required this.averageOrderValue,
    required this.totalItemsSold,
    required this.cashTotal,
    required this.mpesaTotal,
    required this.cardTotal,
    required this.categoryTotals,
    required this.topProducts,
    this.openTabsCount = 0,
    this.openTabsTotal = 0.0,
    this.voidedCount = 0,
    this.voidedTotal = 0.0,
    this.cashierSummaries = const [],
  });

  static const empty = ReportSummary(
    totalRevenue: 0,
    totalOrders: 0,
    averageOrderValue: 0,
    totalItemsSold: 0,
    cashTotal: 0,
    mpesaTotal: 0,
    cardTotal: 0,
    categoryTotals: {
      'food': 0,
      'beer': 0,
      'spirits': 0,
      'wine': 0,
      'cocktails': 0,
      'soft_drink': 0,
    },
    topProducts: [],
  );
}

final reportsSummaryProvider = Provider<AsyncValue<ReportSummary>>((ref) {
  final ordersAsync = ref.watch(allOrdersProvider);
  final openTabsAsync = ref.watch(openTabsProvider);
  final itemsAsync = ref.watch(allOrderItemsProvider);
  final productsAsync = ref.watch(allDbProductsProvider);
  final range = ref.watch(reportsDateRangeProvider);

  if (ordersAsync is AsyncLoading ||
      openTabsAsync is AsyncLoading ||
      itemsAsync is AsyncLoading ||
      productsAsync is AsyncLoading) {
    return const AsyncLoading();
  }

  if (ordersAsync is AsyncError) {
    return AsyncError(ordersAsync.error ?? 'Error loading orders', ordersAsync.stackTrace ?? StackTrace.current);
  }
  if (itemsAsync is AsyncError) {
    return AsyncError(itemsAsync.error ?? 'Error loading items', itemsAsync.stackTrace ?? StackTrace.current);
  }
  if (productsAsync is AsyncError) {
    return AsyncError(productsAsync.error ?? 'Error loading products', productsAsync.stackTrace ?? StackTrace.current);
  }

  final allOrders = [
    ...(ordersAsync.value ?? []),
    ...(openTabsAsync.value ?? []),
  ];
  final allItems = itemsAsync.value ?? [];
  final allProducts = productsAsync.value ?? [];

  // 1. Filter orders based on date range
  final now = DateTime.now();
  final todayPrefix =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final monthPrefix =
      '${now.year}-${now.month.toString().padLeft(2, '0')}';

  final customDate = ref.watch(reportsCustomDateProvider);
  final customDatePrefix =
      '${customDate.year}-${customDate.month.toString().padLeft(2, '0')}-${customDate.day.toString().padLeft(2, '0')}';

  // Start of current week (Monday)
  final startOfWeek = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: now.weekday - 1));

  final filteredOrders = allOrders.where((order) {
    switch (range) {
      case DateRangeFilter.today:
        return order.createdAt.startsWith(todayPrefix);
      case DateRangeFilter.thisWeek:
        final orderDate = DateTime.tryParse(order.createdAt);
        if (orderDate == null) return false;
        return orderDate.isAfter(startOfWeek) ||
            orderDate.isAtSameMomentAs(startOfWeek);
      case DateRangeFilter.thisMonth:
        return order.createdAt.startsWith(monthPrefix);
      case DateRangeFilter.allTime:
        return true;
      case DateRangeFilter.customDate:
        return order.createdAt.startsWith(customDatePrefix);
    }
  }).toList();

  if (filteredOrders.isEmpty) {
    return const AsyncData(ReportSummary.empty);
  }

  // Separate paid orders from open tabs ('pending') and voided orders ('voided')
  final paidOrders = filteredOrders.where((o) => o.status != 'pending' && o.status != 'voided').toList();
  final openTabOrders = filteredOrders.where((o) => o.status == 'pending').toList();
  final voidedOrders = filteredOrders.where((o) => o.status == 'voided').toList();

  final paidOrderIds = paidOrders.map((o) => o.id).toSet();
  final filteredItems = allItems.where((i) => paidOrderIds.contains(i.orderId)).toList();

  // 2. Aggregate paid totals & per-cashier shift breakdown
  double revenue = 0.0;
  double cash = 0.0;
  double mpesa = 0.0;
  double card = 0.0;
  final cashierMap = <String, ({int count, double total})>{};

  for (final o in paidOrders) {
    revenue += o.total;
    switch (o.paymentMethod.toLowerCase()) {
      case 'cash':
        cash += o.total;
        break;
      case 'mpesa':
        mpesa += o.total;
        break;
      case 'card':
        card += o.total;
        break;
    }

    final cName = (o.cashierName != null && o.cashierName!.trim().isNotEmpty)
        ? o.cashierName!.trim()
        : 'Store Owner';
    final prev = cashierMap[cName];
    cashierMap[cName] = (
      count: (prev?.count ?? 0) + 1,
      total: (prev?.total ?? 0.0) + o.total,
    );
  }

  final cashierSummaries = cashierMap.entries
      .map((e) => CashierShiftSummary(
            cashierName: e.key,
            orderCount: e.value.count,
            totalRevenue: e.value.total,
          ))
      .toList()
    ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

  final totalOrders = paidOrders.length;
  final avgOrder = totalOrders > 0 ? revenue / totalOrders : 0.0;
  final totalItems = filteredItems.fold(0, (sum, i) => sum + i.quantity);

  // 3. Category breakdown
  final productCategoryMap = {for (final p in allProducts) p.id: p.category};
  final categoryTotals = AppCategories.emptyCategoryTotals();

  for (final item in filteredItems) {
    final cat = (item.productId != null ? productCategoryMap[item.productId] : null) ??
        AppCategories.defaultCategoryDbValue;
    categoryTotals[cat] = (categoryTotals[cat] ?? 0.0) + item.lineTotal;
  }

  // 4. Top products ranking
  final productStats = <String, ({int qty, double revenue, String category})>{};
  for (final item in filteredItems) {
    final prev = productStats[item.productName];
    final cat = (item.productId != null ? productCategoryMap[item.productId] : null) ??
        AppCategories.defaultCategoryDbValue;
    if (prev == null) {
      productStats[item.productName] = (
        qty: item.quantity,
        revenue: item.lineTotal,
        category: cat,
      );
    } else {
      productStats[item.productName] = (
        qty: prev.qty + item.quantity,
        revenue: prev.revenue + item.lineTotal,
        category: prev.category,
      );
    }
  }

  final topProducts = productStats.entries.map((e) {
    return TopProductItem(
      name: e.key,
      quantity: e.value.qty,
      totalRevenue: e.value.revenue,
      category: e.value.category,
    );
  }).toList()
    ..sort((a, b) => b.quantity.compareTo(a.quantity));

  return AsyncData(ReportSummary(
    totalRevenue: revenue,
    totalOrders: totalOrders,
    averageOrderValue: avgOrder,
    totalItemsSold: totalItems,
    cashTotal: cash,
    mpesaTotal: mpesa,
    cardTotal: card,
    categoryTotals: categoryTotals,
    topProducts: topProducts.take(5).toList(),
    openTabsCount: openTabOrders.length,
    openTabsTotal: openTabOrders.fold(0.0, (s, o) => s + o.total),
    voidedCount: voidedOrders.length,
    voidedTotal: voidedOrders.fold(0.0, (s, o) => s + o.total),
    cashierSummaries: cashierSummaries,
  ));
});
