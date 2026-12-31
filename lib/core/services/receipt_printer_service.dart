import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/app_brand.dart';
import '../database/app_database.dart';
import 'crash_logger_service.dart';

class ReceiptPrinterService {
  /// Generate a receipt document formatted for standard 58mm / 80mm thermal printers
  static Future<Uint8List> generateReceiptPdf({
    required Order order,
    required List<OrderItem> items,
    String shopName = AppBrand.defaultShopNameUpper,
    String shopSubtitle = AppBrand.defaultShopSubtitle,
    String shopLocation = AppBrand.defaultShopLocation,
  }) async {
    final pdf = pw.Document();
    final date = DateTime.tryParse(order.createdAt) ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);
    final isPending = order.status == 'pending';
    final isVoided = order.status == 'voided';

    // Roll paper format: 80mm width with continuous vertical height
    const pageFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              // Header
              pw.Text(
                shopName,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                shopSubtitle,
                style: const pw.TextStyle(fontSize: 9),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                shopLocation,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 0.5),

              // Order Details
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    isPending ? 'Bill: ${order.orderNumber}' : 'Order: ${order.orderNumber}',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    isPending
                        ? 'UNPAID BILL'
                        : (isVoided ? 'VOIDED' : order.paymentMethod.toUpperCase()),
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Date: $formattedDate', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(
                    'Served by: ${(order.cashierName != null && order.cashierName!.trim().isNotEmpty) ? order.cashierName : 'Store Owner'}',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
              if (order.customerName != null && (order.customerName ?? '').isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Text('Customer: ${order.customerName ?? ""}', style: const pw.TextStyle(fontSize: 8)),
                ),
              ],
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 0.5),

              // Items Header
              pw.Row(
                children: [
                  pw.Expanded(flex: 5, child: pw.Text('Item', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 2, child: pw.Text('Qty', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 3, child: pw.Text('Price', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 3, child: pw.Text('Total', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                ],
              ),
              pw.SizedBox(height: 3),

              // Item Lines
              ...items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(flex: 5, child: pw.Text(item.productName, style: const pw.TextStyle(fontSize: 8))),
                      pw.Expanded(flex: 2, child: pw.Text('${item.quantity}x', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 8))),
                      pw.Expanded(flex: 3, child: pw.Text(item.unitPrice.toStringAsFixed(0), textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 8))),
                      pw.Expanded(flex: 3, child: pw.Text(item.lineTotal.toStringAsFixed(0), textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold))),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 0.5),

              // Totals
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('KES ${order.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
              if (order.taxAmount > 0) ...[
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('VAT / Tax:', style: const pw.TextStyle(fontSize: 9)),
                    pw.Text('KES ${order.taxAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ],
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    isPending ? 'BALANCE DUE:' : (isVoided ? 'VOIDED:' : 'TOTAL PAID:'),
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('KES ${order.total.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5),

              // Footer
              pw.SizedBox(height: 4),
              pw.Text(
                'Thank you for dining with us!',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                'Great food, cold drinks & good vibes guaranteed.',
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Print receipt via Android PrintManager (Bluetooth, WiFi, USB thermal printers)
  static Future<void> printReceipt({
    required Order order,
    required List<OrderItem> items,
  }) async {
    try {
      final pdfBytes = await generateReceiptPdf(order: order, items: items);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: 'receipt_${order.orderNumber}',
      );
    } catch (e) {
      CrashLoggerService.logWarning(
        'Thermal printing cancelled or printer unavailable: $e',
        category: ErrorCategory.device,
        context: {'orderNumber': order.orderNumber},
      );
    }
  }

  /// Share formatted text and PDF receipt via WhatsApp, SMS, or Email
  static Future<void> shareReceipt({
    required Order order,
    required List<OrderItem> items,
    required BuildContext context,
  }) async {
    final date = DateTime.tryParse(order.createdAt) ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);

    final isPending = order.status == 'pending';
    final isVoided = order.status == 'voided';
    final servedBy = (order.cashierName != null && order.cashierName!.trim().isNotEmpty)
        ? order.cashierName!
        : 'Store Owner';
    final sb = StringBuffer();
    sb.writeln('*${AppBrand.defaultShopNameUpper}*');
    sb.writeln(isPending ? 'Bill (Open Tab): *${order.orderNumber}*' : 'Receipt: *${order.orderNumber}*');
    sb.writeln('Date: $formattedDate');
    sb.writeln('Served by: $servedBy');
    if (order.customerName != null) sb.writeln('Customer: ${order.customerName}');
    sb.writeln('--------------------------------');
    for (final item in items) {
      sb.writeln('${item.quantity}x ${item.productName} - KES ${item.lineTotal.toStringAsFixed(2)}');
    }
    sb.writeln('--------------------------------');
    sb.writeln('Subtotal: KES ${order.subtotal.toStringAsFixed(2)}');
    if (order.taxAmount > 0) {
      sb.writeln('Tax: KES ${order.taxAmount.toStringAsFixed(2)}');
    }
    sb.writeln(
      isPending
          ? '*BALANCE DUE: KES ${order.total.toStringAsFixed(2)}*'
          : '*TOTAL: KES ${order.total.toStringAsFixed(2)}*',
    );
    sb.writeln(
      isPending
          ? 'Status: OPEN TAB (UNPAID)'
          : (isVoided ? 'Status: VOIDED' : 'Payment: ${order.paymentMethod.toUpperCase()} (PAID)'),
    );
    sb.writeln('\nThank you for choosing ${AppBrand.defaultShopName}!');

    final pdfBytes = await generateReceiptPdf(order: order, items: items);
    final xFile = XFile.fromData(
      pdfBytes,
      name: '${isPending ? 'Bill' : 'Receipt'}_${order.orderNumber}.pdf',
      mimeType: 'application/pdf',
    );

    await Share.shareXFiles(
      [xFile],
      text: sb.toString(),
      subject: '${AppBrand.appName} ${isPending ? 'Bill' : 'Receipt'} - ${order.orderNumber}',
    );
  }
}
