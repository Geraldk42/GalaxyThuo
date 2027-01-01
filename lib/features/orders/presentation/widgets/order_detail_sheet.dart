import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/security/pin_service.dart';
import '../../../../core/security/widgets/pin_pad_view.dart';
import '../../../../core/services/mpesa_service.dart';
import '../../../../core/sync/sync_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../sell/data/providers/cart_provider.dart';
import '../../../sell/data/providers/database_provider.dart';
import '../../../settings/data/providers/payment_methods_provider.dart';
import '../../data/providers/orders_provider.dart';
import 'order_receipt_dialog.dart';

class OrderDetailSheet extends ConsumerWidget {
  final Order order;

  const OrderDetailSheet({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(orderItemsProvider(order.id));
    final date = DateTime.tryParse(order.createdAt) ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);

    final paymentEmoji = switch (order.paymentMethod.toLowerCase()) {
      'cash' => '💵 Cash',
      'mpesa' => '📱 M-Pesa',
      'card' => '💳 Card',
      _ => order.paymentMethod,
    };

    final custName = order.customerName;
    final isPending = order.status == 'pending';
    final isVoided = order.status == 'voided';

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedDate,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (context) {
                        final shopMap = ref.watch(orderShopMapProvider).value ?? {};
                        final shopName = shopMap[order.id]?.shopName ?? 'Main Shop';
                        final staffName = order.cashierName;
                        return Text(
                          'Shop: $shopName${staffName != null && staffName.isNotEmpty ? ' • Staff: $staffName' : ''}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPending
                        ? const Color(0xFFFEF3C7)
                        : (isVoided ? const Color(0xFFFEE2E2) : const Color(0xFFE8F5E9)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isPending
                            ? Icons.schedule_rounded
                            : (isVoided ? Icons.cancel_rounded : Icons.check_circle_rounded),
                        size: 14,
                        color: isPending
                            ? const Color(0xFFB45309)
                            : (isVoided ? const Color(0xFFB91C1C) : const Color(0xFF2E7D32)),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPending ? 'OPEN TAB' : (isVoided ? 'VOIDED' : 'PAID'),
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: isPending
                              ? const Color(0xFFB45309)
                              : (isVoided ? const Color(0xFFB91C1C) : const Color(0xFF2E7D32)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Payment & Customer Info bar
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Payment: ',
                      style: GoogleFonts.inter(fontSize: 13, color: AppColors.textMedium),
                    ),
                    Text(
                      paymentEmoji,
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                  ],
                ),
                if (custName != null && custName.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.textLight),
                      const SizedBox(width: 4),
                      Text(
                        custName,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Items list
          Flexible(
            child: itemsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32.0),
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text('Failed to load line items: $e', style: const TextStyle(color: Colors.red)),
              ),
              data: (items) {
                return ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 16, thickness: 0.5),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${item.quantity}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                '${formatPrice(item.unitPrice)} each',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.textLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatPrice(item.lineTotal),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          const Divider(height: 1),

          // Total Summary section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Subtotal', style: GoogleFonts.inter(color: AppColors.textLight, fontSize: 13)),
                    Text(formatPrice(order.subtotal), style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
                if (order.taxAmount > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('VAT (16%)', style: GoogleFonts.inter(color: AppColors.textLight, fontSize: 13)),
                      Text(formatPrice(order.taxAmount), style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.textDark),
                    ),
                    Text(
                      formatPrice(order.total),
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 20, color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action Buttons: Open Tab actions / View Receipt / Owner-PIN Void
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isPending) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ref.read(activeTabProvider.notifier).state = order;
                            Navigator.of(context).pop();
                            context.go('/');
                          },
                          icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                          label: Text(
                            'Add Items',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showSettleTabDialog(context, ref),
                          icon: const Icon(Icons.payments_rounded, size: 18),
                          label: Text(
                            'Settle Tab',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final items = itemsAsync.value ?? [];
                      showDialog(
                        context: context,
                        builder: (_) => OrderReceiptDialog(order: order, items: items),
                      );
                    },
                    icon: const Icon(Icons.receipt_long_rounded, size: 20),
                    label: Text(
                      isPending ? 'Print Tab Bill' : 'View Official Receipt',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
                if (!isVoided) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _promptOwnerPinAndVoid(context, ref),
                    icon: const Icon(Icons.block_rounded, size: 16, color: AppColors.error),
                    label: Text(
                      'Void Order (Owner PIN)',
                      style: GoogleFonts.inter(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSettleTabDialog(BuildContext context, WidgetRef ref) async {
    final methods = ref.read(paymentMethodsProvider).activeMethods;
    final available = methods.isNotEmpty ? methods : PaymentMethod.values;

    final chosen = await showDialog<PaymentMethod>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Settle Tab • ${formatPrice(order.total)}',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 17, color: ctx.inkColor),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Select payment method for ${order.customerName ?? order.orderNumber}:',
              style: GoogleFonts.inter(fontSize: 13, color: ctx.inkSecondaryColor),
            ),
            const SizedBox(height: 12),
            ...available.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(m),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(color: ctx.borderColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    '${m.emoji}  ${m.label}',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: ctx.inkColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: GoogleFonts.inter(color: ctx.inkSecondaryColor)),
          ),
        ],
      ),
    );

    if (chosen == null || !context.mounted) return;

    if (chosen == PaymentMethod.mpesa) {
      final confirmed = await _showMpesaSettleDialog(context);
      if (confirmed != true || !context.mounted) return;
    }

    try {
      final db = ref.read(databaseProvider);
      await db.orderDao.settleTab(
        orderId: order.id,
        paymentMethod: chosen.dbValue,
      );
      ref.read(syncProvider.notifier).syncNow();
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tab settled via ${chosen.label}!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to settle tab: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<bool?> _showMpesaSettleDialog(BuildContext context) {
    final phoneCtrl = TextEditingController();
    bool waiting = false;
    bool cancelled = false;
    String? statusMsg;
    bool isError = false;

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> sendPrompt() async {
            final normalized = MpesaService.normalizeKenyanPhone(phoneCtrl.text);
            if (normalized == null) {
              setDialogState(() {
                statusMsg = 'Enter a valid Kenyan phone number (e.g. 0712345678).';
                isError = true;
              });
              return;
            }

            setDialogState(() {
              waiting = true;
              cancelled = false;
              statusMsg = 'Sending M-Pesa prompt to ${phoneCtrl.text.trim()}...';
              isError = false;
            });

            try {
              final checkoutId = await MpesaService.initiateStkPush(
                phone254: normalized,
                amount: order.total,
                accountReference: order.orderNumber,
                transactionDesc: 'Settle ${order.customerName ?? order.orderNumber}',
              );

              if (!ctx.mounted) return;
              setDialogState(() {
                statusMsg = 'Prompt sent! Waiting for customer M-Pesa PIN...';
                isError = false;
              });

              final result = await MpesaService.pollStkStatus(
                checkoutRequestId: checkoutId,
                isCancelled: () => cancelled || !ctx.mounted,
              );

              if (!ctx.mounted) return;
              if (result.isPaid) {
                Navigator.of(ctx).pop(true);
              } else {
                setDialogState(() {
                  waiting = false;
                  statusMsg = result.message;
                  isError = true;
                });
              }
            } catch (e) {
              if (!ctx.mounted) return;
              setDialogState(() {
                waiting = false;
                statusMsg = e is StateError ? e.message : 'M-Pesa STK Push failed.';
                isError = true;
              });
            }
          }

          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.phone_android_rounded, color: AppColors.success, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'M-Pesa • ${formatPrice(order.total)}',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 17, color: ctx.inkColor),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Send an STK Push prompt to the customer, or confirm if they already paid via Till/Paybill.',
                  style: GoogleFonts.inter(fontSize: 12.5, color: ctx.inkSecondaryColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  enabled: !waiting,
                  style: GoogleFonts.inter(fontSize: 14, color: ctx.inkColor),
                  decoration: InputDecoration(
                    hintText: 'Customer phone (e.g. 0712345678)',
                    hintStyle: GoogleFonts.inter(fontSize: 13, color: ctx.inkMutedColor),
                    prefixIcon: Icon(Icons.dialpad_rounded, size: 18, color: ctx.inkMutedColor),
                    filled: true,
                    fillColor: ctx.elevatedBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: ctx.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: ctx.borderColor),
                    ),
                  ),
                ),
                if (statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (waiting) ...[
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.success),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          statusMsg!,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isError ? AppColors.error : AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: waiting ? null : sendPrompt,
                  icon: const Icon(Icons.send_to_mobile_rounded, size: 18),
                  label: Text(
                    waiting ? 'Waiting for PIN...' : 'Send STK Prompt',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: waiting ? null : () => Navigator.of(ctx).pop(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ctx.inkColor,
                    side: BorderSide(color: ctx.borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Already Paid Manually (Mark Settled)',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cancelled = true;
                  Navigator.of(ctx).pop(false);
                },
                child: Text('Cancel', style: GoogleFonts.inter(color: ctx.inkSecondaryColor)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _promptOwnerPinAndVoid(BuildContext context, WidgetRef ref) async {
    final pinService = PinService();
    final verified = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PinPadView(
        title: 'Owner PIN Required',
        subtitle: 'Enter Store Owner PIN to void ${order.orderNumber} and restore stock.',
        onVerify: (pin) => pinService.verifyPin(pin),
        onSuccess: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );

    if (verified != true || !context.mounted) return;

    try {
      final db = ref.read(databaseProvider);
      final items = await db.orderDao.getItemsFor(order.id);
      await db.orderDao.voidOrder(order.id);
      final shopDao = ref.read(multiShopDaoProvider);
      final activeShopId = ref.read(activeShopIdProvider);
      for (final item in items) {
        final pid = item.productId;
        if (pid != null && pid.isNotEmpty) {
          await shopDao.adjustShopStock(activeShopId, pid, item.quantity);
        }
      }
      ref.read(multiShopRefreshProvider.notifier).state++;
      ref.read(syncProvider.notifier).syncNow();
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${order.orderNumber} voided & stock restored.'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not void order: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }
}
