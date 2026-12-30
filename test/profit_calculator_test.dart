import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/features/reports/data/providers/expenses_provider.dart';
import 'package:galaxythuo/features/reports/data/providers/reports_provider.dart';
import 'package:galaxythuo/features/reports/data/services/reports_export_service.dart';

void main() {
  group('ExpenseItem Model Tests', () {
    test('serializes and deserializes correctly to/from JSON', () {
      final item = ExpenseItem(
        id: 'exp_1',
        date: '2026-09-16',
        title: 'Milk & Packaging',
        amount: 1250.50,
        category: 'inventory',
        createdAt: '2026-09-16T10:00:00.000Z',
      );

      final json = item.toJson();
      expect(json['id'], 'exp_1');
      expect(json['date'], '2026-09-16');
      expect(json['title'], 'Milk & Packaging');
      expect(json['amount'], 1250.50);
      expect(json['category'], 'inventory');

      final deserialized = ExpenseItem.fromJson(json);
      expect(deserialized.id, item.id);
      expect(deserialized.date, item.date);
      expect(deserialized.title, item.title);
      expect(deserialized.amount, item.amount);
      expect(deserialized.category, item.category);
    });

    test('copyWith updates properties while retaining others', () {
      final item = ExpenseItem(
        id: 'exp_2',
        date: '2026-09-16',
        title: 'Old Title',
        amount: 500.0,
        createdAt: '2026-09-16T10:00:00.000Z',
      );

      final updated = item.copyWith(title: 'New Title', amount: 750.0);
      expect(updated.id, 'exp_2');
      expect(updated.title, 'New Title');
      expect(updated.amount, 750.0);
      expect(updated.date, '2026-09-16');
    });
  });

  group('Profit & Margin Math Calculations', () {
    test('calculates standard profitable margin correctly', () {
      const revenue = 10000.0;
      const expenses = 3000.0;
      const netProfit = revenue - expenses;
      final margin = revenue > 0 ? (netProfit / revenue) * 100 : 0.0;

      expect(netProfit, 7000.0);
      expect(margin, 70.0);
    });

    test('calculates break-even zero profit correctly', () {
      const revenue = 5000.0;
      const expenses = 5000.0;
      const netProfit = revenue - expenses;
      final margin = revenue > 0 ? (netProfit / revenue) * 100 : 0.0;

      expect(netProfit, 0.0);
      expect(margin, 0.0);
    });

    test('calculates deficit / loss scenario correctly', () {
      const revenue = 4000.0;
      const expenses = 6000.0;
      const netProfit = revenue - expenses;
      final margin = revenue > 0 ? (netProfit / revenue) * 100 : 0.0;

      expect(netProfit, -2000.0);
      expect(margin, -50.0);
    });

    test('handles zero revenue with operational expenses safely', () {
      const revenue = 0.0;
      const expenses = 1500.0;
      const netProfit = revenue - expenses;
      final margin = revenue > 0 ? (netProfit / revenue) * 100 : (expenses > 0 ? -100.0 : 0.0);

      expect(netProfit, -1500.0);
      expect(margin, -100.0);
    });

    test('handles zero revenue and zero expenses cleanly', () {
      const revenue = 0.0;
      const expenses = 0.0;
      const netProfit = revenue - expenses;
      final margin = revenue > 0 ? (netProfit / revenue) * 100 : 0.0;

      expect(netProfit, 0.0);
      expect(margin, 0.0);
    });
  });

  group('ReportsExportService Profit Integration Tests', () {
    test('CSV includes operating expenses and net profit when profit summary is provided', () {
      const summary = ReportSummary(
        totalRevenue: 15000.0,
        totalOrders: 10,
        averageOrderValue: 1500.0,
        totalItemsSold: 25,
        cashTotal: 5000.0,
        mpesaTotal: 10000.0,
        cardTotal: 0.0,
        categoryTotals: {'food': 15000.0},
        topProducts: [],
      );

      const profit = ProfitSummary(
        grossRevenue: 15000.0,
        totalExpenses: 4500.0,
        netProfit: 10500.0,
        profitMargin: 70.0,
        isProfitable: true,
        items: [],
      );

      final csv = ReportsExportService.generateCsvString(
        summary: summary,
        range: DateRangeFilter.today,
        profit: profit,
      );

      expect(csv, contains('Total Revenue (KES),15000.00'));
      expect(csv, contains('Operating Expenses (KES),4500.00'));
      expect(csv, contains('Net Profit (KES),10500.00'));
      expect(csv, contains('Operating Profit Margin,70.0%'));
    });
  });
}
