import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/providers/cart_provider.dart';

/// Excel-style compact table/list view for fast bar & restaurant catalog scanning.
/// Tapping anywhere on a row adds the item to the cart.
class ProductListTable extends ConsumerWidget {
  final List<Product> products;

  const ProductListTable({super.key, required this.products});

  void _onRowTap(BuildContext context, WidgetRef ref, Product product) {
    if (product.stockQuantity <= 0) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} is currently out of stock'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    final added = ref.read(cartProvider.notifier).addItem(product);
    if (!added) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot add more: only ${product.stockQuantity} in stock'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final cartQtyMap = {
      for (final item in cart) item.productId: item.quantity,
    };

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;
    final headerBg = isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF3F2EE);
    final zebraBg = isDark ? const Color(0xFF171513) : const Color(0xFFFAF9F6);
    final borderColor = isDark ? AppColors.darkBorderHairline : AppColors.borderHairline;
    final textPrimary = isDark ? AppColors.darkInk : AppColors.ink;
    final textSecondary = isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // ── Excel-style Header Row ────────────────────────────────────
            Container(
              color: headerBg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      'NO',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Text(
                      'ITEM',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      'STOCK',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: Text(
                      'PRICE',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 34),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: borderColor),

            // ── Scrollable Rows ───────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: products.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  thickness: 0.5,
                  color: borderColor,
                ),
                itemBuilder: (context, index) {
                  final p = products[index];
                  final isOutOfStock = p.stockQuantity <= 0;
                  final isLowStock = !isOutOfStock && p.stockQuantity <= p.lowStockThreshold;
                  final qtyInCart = cartQtyMap[p.id] ?? 0;

                  final rowColor = qtyInCart > 0
                      ? AppColors.primary.withValues(alpha: isDark ? 0.14 : 0.08)
                      : (index.isOdd ? zebraBg : cardBg);

                  return Material(
                    color: rowColor,
                    child: InkWell(
                      onTap: () => _onRowTap(context, ref, p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        child: Row(
                          children: [
                            // Row number
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${index + 1}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: textSecondary,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),

                            // Item emoji + name + optional cart badge
                            Expanded(
                              flex: 5,
                              child: Row(
                                children: [
                                  Text(
                                    AppColors.categoryEmoji(p.category),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: isOutOfStock ? textSecondary : textPrimary,
                                        decoration: isOutOfStock ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                  ),
                                  if (qtyInCart > 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${qtyInCart}x',
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Stock column
                            SizedBox(
                              width: 48,
                              child: Text(
                                isOutOfStock ? '0' : '${p.stockQuantity}',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: isOutOfStock || isLowStock ? FontWeight.w700 : FontWeight.w500,
                                  color: isOutOfStock
                                      ? AppColors.error
                                      : (isLowStock ? AppColors.warning : textSecondary),
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),

                            // Price column
                            SizedBox(
                              width: 78,
                              child: Text(
                                formatPrice(p.price),
                                textAlign: TextAlign.right,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isOutOfStock ? textSecondary : AppColors.primary,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),

                            // Add icon
                            const SizedBox(width: 8),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: isOutOfStock
                                    ? (isDark ? AppColors.darkSurfaceElevated : const Color(0xFFE5E7EB))
                                    : AppColors.primary,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Icon(
                                isOutOfStock ? Icons.block_rounded : Icons.add_rounded,
                                size: 16,
                                color: isOutOfStock ? textSecondary : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
