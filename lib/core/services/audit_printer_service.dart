import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/app_brand.dart';
import '../models/shop_models.dart';
import '../utils/currency_formatter.dart';
import 'crash_logger_service.dart';

class AuditPrinterService {
  static const _thermalFormat = PdfPageFormat(
    80 * PdfPageFormat.mm,
    double.infinity,
    marginAll: 4 * PdfPageFormat.mm,
  );

  static String _fmtDate(DateTime? dt) {
    if (dt == null) return '-';
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  // ── 1. Single Stock Transfer / Dispatch Voucher ───────────────────────────

  static Future<Uint8List> generateTransferVoucherPdf({
    required StockTransfer transfer,
    required String businessName,
    bool isThermal = true,
  }) async {
    final pdf = pw.Document();
    final pageFormat = isThermal ? _thermalFormat : PdfPageFormat.a4;

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: isThermal ? null : const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    businessName.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: isThermal ? 13 : 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'STOCK TRANSFER / DISPATCH VOUCHER',
                    style: pw.TextStyle(
                      fontSize: isThermal ? 9.5 : 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                  pw.Text(
                    'Powered by ${AppBrand.appName} POS',
                    style: pw.TextStyle(
                      fontSize: isThermal ? 7.5 : 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.Divider(),
            _kv('Reference No:', transfer.transferNumber, isThermal),
            _kv('Status:', transfer.status.label.toUpperCase(), isThermal),
            _kv('Created:', _fmtDate(transfer.createdAt), isThermal),
            pw.SizedBox(height: 6),
            _kv('From (Source):', transfer.fromShopName, isThermal),
            _kv('To (Destination):', transfer.toShopName, isThermal),
            pw.Divider(),
            pw.Text(
              'ITEM DETAILS',
              style: pw.TextStyle(
                fontSize: isThermal ? 9 : 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            _kv('Product:', transfer.productName, isThermal),
            _kv('Quantity:', '${transfer.quantity} units', isThermal),
            pw.Divider(),
            pw.Text(
              'AUDIT PAPER TRAIL (ACTORS)',
              style: pw.TextStyle(
                fontSize: isThermal ? 9 : 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            _kv('Initiated / Requested By:', transfer.requestedByName, isThermal),
            if (transfer.approvedByName != null)
              _kv('Reviewed / Approved By:', transfer.approvedByName!, isThermal),
            if (transfer.dispatchedByName != null) ...[
              _kv('Dispatched By:', transfer.dispatchedByName!, isThermal),
              _kv('Dispatched At:', _fmtDate(transfer.dispatchedAt), isThermal),
            ],
            if (transfer.receivedByName != null) ...[
              _kv('Received By:', transfer.receivedByName!, isThermal),
              _kv('Received At:', _fmtDate(transfer.receivedAt), isThermal),
            ],
            if (transfer.notes != null && transfer.notes!.trim().isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                'Notes: ${transfer.notes!.trim()}',
                style: pw.TextStyle(fontSize: isThermal ? 8 : 10, color: PdfColors.grey800),
              ),
            ],
            pw.SizedBox(height: 16),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Dispatched Sign: ___________', style: pw.TextStyle(fontSize: isThermal ? 7.5 : 10)),
                pw.Text('Received Sign: ___________', style: pw.TextStyle(fontSize: isThermal ? 7.5 : 10)),
              ],
            ),
          ],
        ),
      ),
    );
    return pdf.save();
  }

  // ── 2. Full Stock Transfers & Dispatches Audit Report ─────────────────────

  static Future<Uint8List> generateTransferAuditReportPdf({
    required List<StockTransfer> transfers,
    required String businessName,
    required String generatedBy,
    bool isThermal = false,
  }) async {
    final pdf = pw.Document();
    final nowStr = _fmtDate(DateTime.now());

    if (isThermal) {
      pdf.addPage(
        pw.Page(
          pageFormat: _thermalFormat,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(businessName.toUpperCase(),
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                    pw.Text('STOCK TRANSFER AUDIT',
                        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Generated: $nowStr', style: const pw.TextStyle(fontSize: 7.5)),
                    pw.Text('Actor: $generatedBy', style: const pw.TextStyle(fontSize: 7.5)),
                  ],
                ),
              ),
              pw.Divider(),
              ...transfers.map((t) => pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('${t.transferNumber} [${t.status.label}]',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                      pw.Text('${t.quantity} x ${t.productName}',
                          style: const pw.TextStyle(fontSize: 8)),
                      pw.Text('${t.fromShopName} -> ${t.toShopName}',
                          style: const pw.TextStyle(fontSize: 7.5)),
                      pw.Text('Req: ${t.requestedByName}'
                          '${t.dispatchedByName != null ? ' | Disp: ${t.dispatchedByName}' : ''}'
                          '${t.receivedByName != null ? ' | Rec: ${t.receivedByName}' : ''}',
                          style: const pw.TextStyle(fontSize: 7)),
                      pw.Divider(thickness: 0.4),
                    ],
                  )),
            ],
          ),
        ),
      );
      return pdf.save();
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(businessName.toUpperCase(),
                      style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  pw.Text('STOCK REQUESTS, DISPATCHES & RECEIPTS AUDIT REPORT',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Generated: $nowStr', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Generated By: $generatedBy', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Total Records: ${transfers.length}',
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: const [
              'Ref #',
              'Date',
              'From -> To',
              'Product (Qty)',
              'Status',
              'Actors (Req / Disp / Rec)',
            ],
            data: transfers.map((t) {
              final actors = [
                'Req: ${t.requestedByName}',
                if (t.dispatchedByName != null) 'Disp: ${t.dispatchedByName}',
                if (t.receivedByName != null) 'Rec: ${t.receivedByName}',
              ].join('\n');
              return [
                t.transferNumber,
                DateFormat('dd MMM yy\nhh:mm a').format(t.createdAt),
                '${t.fromShopName}\n-> ${t.toShopName}',
                '${t.productName}\n(${t.quantity})',
                t.status.label.toUpperCase(),
                actors,
              ];
            }).toList(),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  // ── 3. Owner Stock Consumption Voucher & Audit Report ─────────────────────

  static Future<Uint8List> generateConsumptionVoucherPdf({
    required StockConsumption consumption,
    required String businessName,
    bool isThermal = true,
  }) async {
    final pdf = pw.Document();
    final pageFormat = isThermal ? _thermalFormat : PdfPageFormat.a4;

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: isThermal ? null : const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(businessName.toUpperCase(),
                      style: pw.TextStyle(fontSize: isThermal ? 13 : 18, fontWeight: pw.FontWeight.bold)),
                  pw.Text('OWNER STOCK CONSUMPTION VOUCHER',
                      style: pw.TextStyle(fontSize: isThermal ? 9.5 : 12, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
            pw.Divider(),
            _kv('Date:', _fmtDate(consumption.createdAt), isThermal),
            _kv('Location:', consumption.shopName, isThermal),
            _kv('Product:', consumption.productName, isThermal),
            _kv('Quantity:', '${consumption.quantity} units', isThermal),
            _kv('Unit Price:', formatPrice(consumption.unitPrice), isThermal),
            _kv('Total Value:', formatPrice(consumption.totalValue), isThermal),
            pw.Divider(),
            _kv('Reason:', consumption.reason, isThermal),
            _kv('Authorized By:', consumption.consumedByName, isThermal),
            _kv('Auth Method:',
                consumption.authMethod == 'biometric' ? 'Biometric' : 'Owner PIN', isThermal),
            if (consumption.notes != null && consumption.notes!.trim().isNotEmpty)
              _kv('Notes:', consumption.notes!.trim(), isThermal),
            pw.SizedBox(height: 16),
            pw.Divider(borderStyle: pw.BorderStyle.dashed),
            pw.SizedBox(height: 6),
            pw.Text('Owner Signature: ______________________',
                style: pw.TextStyle(fontSize: isThermal ? 8 : 10)),
          ],
        ),
      ),
    );
    return pdf.save();
  }

  static Future<Uint8List> generateConsumptionAuditReportPdf({
    required List<StockConsumption> consumptions,
    required String businessName,
    required String generatedBy,
    bool isThermal = false,
  }) async {
    final pdf = pw.Document();
    final nowStr = _fmtDate(DateTime.now());
    final totalVal = consumptions.fold<double>(0.0, (s, c) => s + c.totalValue);

    if (isThermal) {
      pdf.addPage(
        pw.Page(
          pageFormat: _thermalFormat,
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(businessName.toUpperCase(),
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                    pw.Text('STOCK CONSUMPTION AUDIT',
                        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Generated: $nowStr', style: const pw.TextStyle(fontSize: 7.5)),
                    pw.Text('Actor: $generatedBy', style: const pw.TextStyle(fontSize: 7.5)),
                  ],
                ),
              ),
              pw.Divider(),
              ...consumptions.map((c) => pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('${c.quantity} x ${c.productName} (${formatPrice(c.totalValue)})',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                      pw.Text('${c.shopName} | ${c.reason}', style: const pw.TextStyle(fontSize: 7.5)),
                      pw.Text('By: ${c.consumedByName} (${c.authMethod}) | ${_fmtDate(c.createdAt)}',
                          style: const pw.TextStyle(fontSize: 7)),
                      pw.Divider(thickness: 0.4),
                    ],
                  )),
              pw.Text('TOTAL VALUE: ${formatPrice(totalVal)}',
                  style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      );
      return pdf.save();
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(businessName.toUpperCase(),
                      style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  pw.Text('OWNER STOCK CONSUMPTION AUDIT REPORT',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Generated: $nowStr', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Generated By: $generatedBy', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text('Total Value: ${formatPrice(totalVal)}',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: const ['Date', 'Location', 'Product (Qty)', 'Value', 'Reason', 'Authorized By'],
            data: consumptions
                .map((c) => [
                      _fmtDate(c.createdAt),
                      c.shopName,
                      '${c.productName} (×${c.quantity})',
                      formatPrice(c.totalValue),
                      c.reason,
                      '${c.consumedByName}\n(${c.authMethod})',
                    ])
                .toList(),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static pw.Widget _kv(String label, String value, bool isThermal) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: isThermal ? 8 : 10, color: PdfColors.grey700)),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: isThermal ? 8 : 10, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ── Print / Share Helpers ─────────────────────────────────────────────────

  static Future<void> printPdf(BuildContext context, Uint8List bytes, String jobName) async {
    try {
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: jobName);
    } catch (e) {
      CrashLoggerService.logWarning(
        'Audit print failed: $e',
        category: ErrorCategory.device,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not print document: $e')),
        );
      }
    }
  }

  static Future<void> sharePdf(BuildContext context, Uint8List bytes, String fileName) async {
    try {
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName)],
        subject: fileName,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share PDF: $e')),
        );
      }
    }
  }
}
