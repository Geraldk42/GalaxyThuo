import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/services/receipt_printer_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class OrderReceiptDialog extends StatelessWidget {
  final Order order;
  final List<OrderItem> items;

  const OrderReceiptDialog({
    super.key,
    required this.order,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(order.createdAt) ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);
    final customerName = order.customerName;
    final servedBy = (order.cashierName != null && order.cashierName!.trim().isNotEmpty)
        ? order.cashierName!
        : 'Store Owner';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              decoration: BoxDecoration(
                color: context.accentTintBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.borderColor),
                    ),
                    child: const Icon(Icons.receipt_long_rounded, size: 24, color: AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'GALAXYTHUO BAR & GRILL',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: 0.5,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'Food, Cold Drinks & Lounge',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: context.inkSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.primaryLight.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      order.status == 'pending'
                          ? 'CUSTOMER BILL • ${order.orderNumber}'
                          : 'RECEIPT ${order.orderNumber}',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: context.inkColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Middle Scrollable receipt content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Date & Payment Method
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Date:', style: GoogleFonts.inter(fontSize: 12, color: context.inkMutedColor)),
                        Text(formattedDate, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: context.inkColor)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Served by:', style: GoogleFonts.inter(fontSize: 12, color: context.inkMutedColor)),
                        Text(servedBy, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: context.inkColor)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order.status == 'pending' ? 'Status:' : 'Payment:',
                          style: GoogleFonts.inter(fontSize: 12, color: context.inkMutedColor),
                        ),
                        Text(
                          order.status == 'pending'
                              ? 'OPEN TAB (UNPAID)'
                              : (order.status == 'voided' ? 'VOIDED' : order.paymentMethod.toUpperCase()),
                          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ],
                    ),
                    if (customerName != null && customerName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Customer:', style: GoogleFonts.inter(fontSize: 12, color: context.inkMutedColor)),
                          Text(customerName, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: context.inkColor)),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),
                    _buildDottedDivider(),
                    const SizedBox(height: 12),

                    // Items list
                    ...items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.quantity}x',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  '@ ${formatPrice(item.unitPrice)} each',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: AppColors.textLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatPrice(item.lineTotal),
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    )),

                    const SizedBox(height: 12),
                    _buildDottedDivider(),
                    const SizedBox(height: 12),

                    // Pricing breakdown
                    _buildPriceRow('Subtotal', formatPrice(order.subtotal)),
                    if (order.taxAmount > 0) ...[
                      const SizedBox(height: 4),
                      _buildPriceRow('VAT (16% incl.)', formatPrice(order.taxAmount)),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order.status == 'pending' ? 'BALANCE DUE' : 'TOTAL',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          formatPrice(order.total),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Thank you for dining with us!',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: context.inkSecondaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Action Buttons
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: context.elevatedBg,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          await ReceiptPrinterService.shareReceipt(
                            order: order,
                            items: items,
                            context: context,
                          );
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Could not share receipt: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: Text(
                        'Share',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          await ReceiptPrinterService.printReceipt(
                            order: order,
                            items: items,
                          );
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Could not print receipt: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.print_rounded, size: 16),
                      label: Text(
                        'Print',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMedium)),
        Text(value, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark)),
      ],
    );
  }

  Widget _buildDottedDivider() {
    return Row(
      children: List.generate(
        32,
        (index) => Expanded(
          child: Container(
            color: index % 2 == 0 ? Colors.grey.shade300 : Colors.transparent,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}
