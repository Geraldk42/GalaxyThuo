import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/expense_item.dart';
import 'reports_provider.dart';

export '../models/expense_item.dart';

const _expensesStorageKey = 'pos_expenses_store_v1';

class ExpensesNotifier extends StateNotifier<List<ExpenseItem>> {
  final FlutterSecureStorage _storage;
  Future<void>? _initFuture;

  ExpensesNotifier([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(),
        super(const []) {
    _initFuture = _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    try {
      final raw = await _storage.read(key: _expensesStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final items = decoded
            .map((e) => ExpenseItem.fromJson(e as Map<String, dynamic>))
            .toList();
        if (mounted) {
          state = items;
        }
      }
    } catch (_) {}
  }

  Future<void> _saveExpenses(List<ExpenseItem> items) async {
    state = items;
    try {
      final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await _storage.write(key: _expensesStorageKey, value: encoded);
    } catch (_) {}
  }

  static String formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Add an itemized operational expense
  Future<void> addExpense({
    required String title,
    required double amount,
    String category = 'other',
    DateTime? date,
  }) async {
    await _initFuture;
    final targetDate = date ?? DateTime.now();
    final dateKey = formatDateKey(targetDate);

    final newExpense = ExpenseItem(
      id: 'exp_${DateTime.now().millisecondsSinceEpoch}_${state.length}',
      date: dateKey,
      title: title.trim().isEmpty ? 'General Expense' : title.trim(),
      amount: amount.clamp(0.0, 10000000.0),
      category: category,
      createdAt: DateTime.now().toIso8601String(),
    );

    final updated = [...state, newExpense];
    await _saveExpenses(updated);
  }

  /// Delete an expense by its unique identifier
  Future<void> deleteExpense(String id) async {
    await _initFuture;
    final updated = state.where((e) => e.id != id).toList();
    await _saveExpenses(updated);
  }

  /// Convenient quick setter for an entire day's lump-sum expense.
  /// Replaces all expenses for that date with a single general expense.
  Future<void> setQuickDailyExpense({
    required double amount,
    DateTime? date,
  }) async {
    await _initFuture;
    final targetDate = date ?? DateTime.now();
    final dateKey = formatDateKey(targetDate);

    // Filter out previous entries for this exact date
    final remaining = state.where((e) => e.date != dateKey).toList();

    if (amount > 0) {
      final quickItem = ExpenseItem(
        id: 'exp_${DateTime.now().millisecondsSinceEpoch}',
        date: dateKey,
        title: 'Operating Expenses',
        amount: amount.clamp(0.0, 10000000.0),
        category: 'general',
        createdAt: DateTime.now().toIso8601String(),
      );
      remaining.add(quickItem);
    }

    await _saveExpenses(remaining);
  }
}

final expensesProvider =
    StateNotifierProvider<ExpensesNotifier, List<ExpenseItem>>((ref) {
  return ExpensesNotifier();
});

class PeriodExpenses {
  final List<ExpenseItem> items;
  final double total;

  const PeriodExpenses({
    required this.items,
    required this.total,
  });

  static const empty = PeriodExpenses(items: [], total: 0.0);
}

/// Computes the expenses that fall within the currently selected report period.
final periodExpensesProvider = Provider<PeriodExpenses>((ref) {
  final allExpenses = ref.watch(expensesProvider);
  final range = ref.watch(reportsDateRangeProvider);
  final customDate = ref.watch(reportsCustomDateProvider);

  final now = DateTime.now();
  final todayKey = ExpensesNotifier.formatDateKey(now);
  final customKey = ExpensesNotifier.formatDateKey(customDate);
  final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';

  final startOfWeek = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: now.weekday - 1));
  final endOfWeek = startOfWeek.add(const Duration(days: 7));

  final filtered = allExpenses.where((exp) {
    switch (range) {
      case DateRangeFilter.today:
        return exp.date == todayKey;
      case DateRangeFilter.customDate:
        return exp.date == customKey;
      case DateRangeFilter.thisWeek:
        final parsed = DateTime.tryParse(exp.date);
        if (parsed == null) return false;
        return (parsed.isAfter(startOfWeek) || parsed.isAtSameMomentAs(startOfWeek)) &&
            parsed.isBefore(endOfWeek);
      case DateRangeFilter.thisMonth:
        return exp.date.startsWith(monthPrefix);
      case DateRangeFilter.allTime:
        return true;
    }
  }).toList();

  final total = filtered.fold<double>(0.0, (sum, item) => sum + item.amount);
  return PeriodExpenses(items: filtered, total: total);
});

class ProfitSummary {
  final double grossRevenue;
  final double totalExpenses;
  final double netProfit;
  final double profitMargin;
  final bool isProfitable;
  final List<ExpenseItem> items;

  const ProfitSummary({
    required this.grossRevenue,
    required this.totalExpenses,
    required this.netProfit,
    required this.profitMargin,
    required this.isProfitable,
    required this.items,
  });

  static const empty = ProfitSummary(
    grossRevenue: 0.0,
    totalExpenses: 0.0,
    netProfit: 0.0,
    profitMargin: 0.0,
    isProfitable: true,
    items: [],
  );
}

/// Automatically computes Net Profit and Profit Margin % based on active revenue and expenses
final profitCalculationProvider = Provider<ProfitSummary>((ref) {
  final summaryAsync = ref.watch(reportsSummaryProvider);
  final expenses = ref.watch(periodExpensesProvider);

  final revenue = summaryAsync.maybeWhen(
    data: (s) => s.totalRevenue,
    orElse: () => 0.0,
  );

  final totalExpenses = expenses.total;
  final netProfit = revenue - totalExpenses;
  final margin = revenue > 0 ? (netProfit / revenue) * 100 : (totalExpenses > 0 ? -100.0 : 0.0);

  return ProfitSummary(
    grossRevenue: revenue,
    totalExpenses: totalExpenses,
    netProfit: netProfit,
    profitMargin: margin,
    isProfitable: netProfit >= 0,
    items: expenses.items,
  );
});
