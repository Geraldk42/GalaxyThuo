import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/features/reports/data/providers/reports_provider.dart';
import 'package:galaxythuo/features/reports/data/services/reports_export_service.dart';

void main() {
  group('ReportSummary Tests', () {
    test('ReportSummary.empty initializes with zeroed metrics', () {
      const summary = ReportSummary.empty;
      expect(summary.totalRevenue, 0.0);
      expect(summary.totalOrders, 0);
      expect(summary.averageOrderValue, 0.0);
      expect(summary.totalItemsSold, 0);
      expect(summary.cashTotal, 0.0);
      expect(summary.mpesaTotal, 0.0);
      expect(summary.cardTotal, 0.0);
      expect(summary.topProducts, isEmpty);
      expect(summary.categoryTotals['food'], 0.0);
      expect(summary.categoryTotals['beer'], 0.0);
      expect(summary.categoryTotals['spirits'], 0.0);
      expect(summary.categoryTotals['wine'], 0.0);
      expect(summary.categoryTotals['cocktails'], 0.0);
      expect(summary.categoryTotals['soft_drink'], 0.0);
    });

    test('DateRangeFilter provides correct readable labels', () {
      expect(DateRangeFilter.today.label, 'Today');
      expect(DateRangeFilter.thisWeek.label, 'This Week');
      expect(DateRangeFilter.thisMonth.label, 'This Month');
      expect(DateRangeFilter.allTime.label, 'All Time');
      expect(DateRangeFilter.customDate.label, 'Specific Date');
    });

    test('ReportsExportService generates valid CSV content with headers and categories', () {
      final summary = ReportSummary(
        totalRevenue: 2500.0,
        totalOrders: 10,
        averageOrderValue: 250.0,
        totalItemsSold: 35,
        cashTotal: 1000.0,
        mpesaTotal: 1500.0,
        cardTotal: 0.0,
        topProducts: [
          const TopProductItem(
            name: 'Nyama Choma Platter',
            quantity: 20,
            totalRevenue: 1600.0,
            category: 'food',
          ),
        ],
        categoryTotals: {
          'food': 1600.0,
          'beer': 500.0,
          'spirits': 400.0,
          'wine': 0.0,
          'cocktails': 0.0,
          'soft_drink': 0.0,
        },
      );

      final csv = ReportsExportService.generateCsvString(
        summary: summary,
        range: DateRangeFilter.thisWeek,
      );

      expect(csv, contains('GALAXYTHUO POS - SALES & REVENUE REPORT'));
      expect(csv, contains('Report Period,This Week'));
      expect(csv, contains('Total Revenue (KES),2500.00'));
      expect(csv, contains('Total Orders Completed,10'));
      expect(csv, contains('M-Pesa,1500.00'));
      expect(csv, contains('Cash,1000.00'));
      expect(csv, contains('Nyama Choma Platter,food,20,1600.00'));

      final customCsv = ReportsExportService.generateCsvString(
        summary: summary,
        range: DateRangeFilter.customDate,
        customPeriodLabel: '10 Sep 2026',
      );
      expect(customCsv, contains('Report Period,10 Sep 2026'));
    });
  });
}
