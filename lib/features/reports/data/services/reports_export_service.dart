import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/expenses_provider.dart';
import '../providers/reports_provider.dart';

class ReportsExportService {
  /// Generate CSV string for Excel / Google Sheets
  static String generateCsvString({
    required ReportSummary summary,
    required DateRangeFilter range,
    String? customPeriodLabel,
    ProfitSummary? profit,
  }) {
    final now = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    final sb = StringBuffer();
    final period = customPeriodLabel ?? range.label;

    // Section 1: Metadata & Executive Summary
    sb.writeln('GALAXYTHUO POS - SALES & REVENUE REPORT');
    sb.writeln('Report Period,$period');
    sb.writeln('Generated At,$now');
    sb.writeln('');
    sb.writeln('SUMMARY METRICS,VALUE');
    sb.writeln('Total Revenue (KES),${summary.totalRevenue.toStringAsFixed(2)}');
    if (profit != null && profit.totalExpenses > 0) {
      sb.writeln('Operating Expenses (KES),${profit.totalExpenses.toStringAsFixed(2)}');
      sb.writeln('Net Profit (KES),${profit.netProfit.toStringAsFixed(2)}');
      sb.writeln('Operating Profit Margin,${profit.profitMargin.toStringAsFixed(1)}%');
    }
    sb.writeln('Total Orders Completed,${summary.totalOrders}');
    sb.writeln('Average Order Value (KES),${summary.averageOrderValue.toStringAsFixed(2)}');
    sb.writeln('Total Items Sold,${summary.totalItemsSold}');
    sb.writeln('');

    // Section 2: Payment Methods Breakdown
    sb.writeln('PAYMENT METHOD BREAKDOWN,AMOUNT (KES)');
    sb.writeln('Cash,${summary.cashTotal.toStringAsFixed(2)}');
    sb.writeln('M-Pesa,${summary.mpesaTotal.toStringAsFixed(2)}');
    sb.writeln('Card,${summary.cardTotal.toStringAsFixed(2)}');
    sb.writeln('');

    // Section 3: Category Breakdown
    sb.writeln('CATEGORY,TOTAL SALES (KES)');
    summary.categoryTotals.forEach((cat, amt) {
      sb.writeln('$cat,${amt.toStringAsFixed(2)}');
    });
    sb.writeln('');

    // Section 4: Top Performing Products
    sb.writeln('TOP PRODUCTS,CATEGORY,UNITS SOLD,REVENUE (KES)');
    for (final p in summary.topProducts) {
      // Escape commas in product names
      final safeName = p.name.contains(',') ? '"${p.name}"' : p.name;
      sb.writeln('$safeName,${p.category},${p.quantity},${p.totalRevenue.toStringAsFixed(2)}');
    }

    return sb.toString();
  }

  /// Share CSV file via WhatsApp, Email, Drive, etc.
  static Future<void> shareCsv({
    required ReportSummary summary,
    required DateRangeFilter range,
    String? customPeriodLabel,
    ProfitSummary? profit,
  }) async {
    final period = customPeriodLabel ?? range.label;
    final csvContent = generateCsvString(
      summary: summary,
      range: range,
      customPeriodLabel: period,
      profit: profit,
    );
    final dateStr = DateFormat('yyyyMMdd').format(DateTime.now());
    final fileName = 'GalaxyThuo_Sales_${range.name}_$dateStr.csv';

    final xFile = XFile.fromData(
      Uint8List.fromList(csvContent.codeUnits),
      name: fileName,
      mimeType: 'text/csv',
    );

    await Share.shareXFiles(
      [xFile],
      text: 'GalaxyThuo Bar & Grill Sales Report ($period) - Generated $dateStr',
      subject: 'Sales Report - $period',
    );
  }

  /// Generate Printable PDF Sales Report
  static Future<Uint8List> generatePdfReport({
    required ReportSummary summary,
    required DateRangeFilter range,
    String? customPeriodLabel,
    ProfitSummary? profit,
  }) async {
    final pdf = pw.Document();
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final period = customPeriodLabel ?? range.label;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'GALAXYTHUO BAR & GRILL',
                        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.pink700),
                      ),
                      pw.Text('Executive Sales & Performance Report', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Period: $period', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Date: $nowStr', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Divider(thickness: 1, color: PdfColors.pink200),
              pw.SizedBox(height: 12),

              // KPI Row
              pw.Row(
                children: [
                  _buildPdfKpiCard('Total Revenue', 'KES ${summary.totalRevenue.toStringAsFixed(2)}', PdfColors.pink50),
                  pw.SizedBox(width: 12),
                  _buildPdfKpiCard('Orders Completed', '${summary.totalOrders}', PdfColors.blue50),
                  pw.SizedBox(width: 12),
                  _buildPdfKpiCard('Avg Order Value', 'KES ${summary.averageOrderValue.toStringAsFixed(2)}', PdfColors.green50),
                  pw.SizedBox(width: 12),
                  _buildPdfKpiCard('Items Sold', '${summary.totalItemsSold}', PdfColors.amber50),
                ],
              ),
              if (profit != null && profit.totalExpenses > 0) ...[
                pw.SizedBox(height: 10),
                pw.Row(
                  children: [
                    _buildPdfKpiCard('Operating Expenses', 'KES ${profit.totalExpenses.toStringAsFixed(2)}', PdfColors.amber50),
                    pw.SizedBox(width: 12),
                    _buildPdfKpiCard('Net Profit', 'KES ${profit.netProfit.toStringAsFixed(2)}', profit.isProfitable ? PdfColors.green50 : PdfColors.red50),
                    pw.SizedBox(width: 12),
                    _buildPdfKpiCard('Profit Margin', '${profit.profitMargin.toStringAsFixed(1)}%', profit.isProfitable ? PdfColors.green50 : PdfColors.red50),
                  ],
                ),
              ],
              pw.SizedBox(height: 20),

              // Payment Methods
              pw.Text('Payment Breakdown', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  pw.Expanded(child: pw.Text('Cash: KES ${summary.cashTotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11))),
                  pw.Expanded(child: pw.Text('M-Pesa: KES ${summary.mpesaTotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11))),
                  pw.Expanded(child: pw.Text('Card: KES ${summary.cardTotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 11))),
                ],
              ),
              pw.SizedBox(height: 16),

              // Category Breakdown Table
              pw.Text('Category Breakdown', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headers: ['Category', 'Sales Total (KES)'],
                data: summary.categoryTotals.entries
                    .map((e) => [e.key.toUpperCase(), 'KES ${e.value.toStringAsFixed(2)}'])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.pink600),
                cellHeight: 22,
                cellStyle: const pw.TextStyle(fontSize: 10),
              ),
              pw.SizedBox(height: 16),

              // Top Products Table
              pw.Text('Top Performing Products', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headers: ['Product Name', 'Category', 'Quantity Sold', 'Revenue (KES)'],
                data: summary.topProducts
                    .map((p) => [p.name, p.category, '${p.quantity} units', 'KES ${p.totalRevenue.toStringAsFixed(2)}'])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.pink600),
                cellHeight: 22,
                cellStyle: const pw.TextStyle(fontSize: 10),
              ),

              pw.Spacer(),
              pw.Divider(thickness: 0.5, color: PdfColors.grey400),
              pw.Center(
                child: pw.Text(
                  'GalaxyThuo POS • Confidential Business Report • Powered by Drift & Supabase',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildPdfKpiCard(String label, String value, PdfColor bg) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
          ],
        ),
      ),
    );
  }

  /// Print or Save PDF Report
  static Future<void> printPdfReport({
    required ReportSummary summary,
    required DateRangeFilter range,
    String? customPeriodLabel,
    ProfitSummary? profit,
  }) async {
    final pdfBytes = await generatePdfReport(
      summary: summary,
      range: range,
      customPeriodLabel: customPeriodLabel,
      profit: profit,
    );
    await Printing.layoutPdf(
      onLayout: (format) async => pdfBytes,
      name: 'GalaxyThuo_Sales_Report_${range.name}',
    );
  }
}
