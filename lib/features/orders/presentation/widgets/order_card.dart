import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import 'order_detail_sheet.dart';

class OrderCard extends ConsumerWidget {
  final Order order;

  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopMap = ref.watch(orderShopMapProvider).value ?? {};
    final shopName = shopMap[order.id]?.shopName ?? 'Main Shop';
    final date = DateTime.tryParse(order.createdAt) ?? DateTime.now();
    final formattedTime = DateFormat('hh:mm a').format(date);
    final formattedDate = DateFormat('dd MMM').format(date);

    final isPending = order.status == 'pending';
    final isVoided = order.status == 'voided';

    final (badgeBg, badgeText, badgeEmoji) = isPending
        ? (const Color(0xFFFEF3C7), const Color(0xFFB45309), '⏳ Open Tab')
        : isVoided
            ? (const Color(0xFFFEE2E2), const Color(0xFFB91C1C), '🚫 Voided')
            : switch (order.paymentMethod.toLowerCase()) {
                'cash' => (const Color(0xFFE8F5E9), const Color(0xFF2E7D32), '💵 Cash'),
                'mpesa' => (const Color(0xFFE3F2FD), const Color(0xFF1565C0), '📱 M-Pesa'),
                'card' => (const Color(0xFFF3E5F5), const Color(0xFF7B1FA2), '💳 Card'),
                _ => (Colors.grey.shade100, Colors.grey.shade800, order.paymentMethod),
              };

    final customer = order.customerName;
    final cashier = order.cashierName;
    final hasCustomer = customer != null && customer.isNotEmpty;
    final hasCashier = cashier != null && cashier.isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => OrderDetailSheet(order: order),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Order number, date & time, payment badge
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              isPending ? '🧾' : (isVoided ? '🚫' : '🛍️'),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.orderNumber,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: context.inkColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '$formattedDate • $formattedTime',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: context.inkSecondaryColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeEmoji,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: badgeText,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.storefront_rounded, size: 13, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            shopName,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasCustomer)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.inkTertiary),
                          const SizedBox(width: 4),
                          Text(
                            'Customer: $customer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    if (hasCashier)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.badge_outlined, size: 14, color: AppColors.inkTertiary),
                          const SizedBox(width: 4),
                          Text(
                            'Staff: $cashier',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Bottom row: Total amount & Details hint
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPending
                              ? 'Balance Due'
                              : (isVoided ? 'Voided Total' : 'Total Paid'),
                          style: GoogleFonts.inter(fontSize: 11, color: context.inkMutedColor),
                        ),
                        Text(
                          formatPrice(order.total),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: isVoided ? AppColors.error : AppColors.primary,
                            decoration: isVoided ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          'View items',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: AppColors.textMedium,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppColors.textLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
