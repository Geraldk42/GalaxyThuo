import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/providers/cart_provider.dart';

class ProductCard extends ConsumerStatefulWidget {
  final Product product;
  const ProductCard({required this.product, super.key});

  @override
  ConsumerState<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends ConsumerState<ProductCard> {
  bool _pressed = false;

  Future<void> _onAdd() async {
    if (widget.product.stockQuantity <= 0) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.product.name} is currently out of stock'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _pressed = true);
    final added = ref.read(cartProvider.notifier).addItem(widget.product);
    if (!added && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot add more: only ${widget.product.stockQuantity} in stock'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    await Future.delayed(const Duration(milliseconds: 120));
    if (mounted) setState(() => _pressed = false);
  }

  Widget _buildProductVisual(Product p) {
    Widget visual;
    final imageUrl = p.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final isLocal = !imageUrl.startsWith('http');
      visual = ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
        child: isLocal
            ? Image.file(
                File(imageUrl),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => _buildEmojiFallback(p),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: AppColors.categoryBg(p.category),
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => _buildEmojiFallback(p),
              ),
      );
    } else {
      visual = _buildEmojiFallback(p);
    }

    final isOutOfStock = p.stockQuantity <= 0;
    final isLowStock = !isOutOfStock && p.stockQuantity <= p.lowStockThreshold;

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: isOutOfStock ? 0.5 : 1.0,
            child: visual,
          ),
        ),
        if (isOutOfStock)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF1D1D1F).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Out of Stock',
                style: GoogleFonts.inter(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          )
        else if (isLowStock)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                '${p.stockQuantity} left',
                style: GoogleFonts.inter(color: const Color(0xFFB45309), fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmojiFallback(Product p) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.categoryBg(p.category),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
      ),
      child: Center(
        child: Text(
          AppColors.categoryEmoji(p.category),
          style: const TextStyle(fontSize: 48),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final isOutOfStock = p.stockQuantity <= 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline, width: 1),
        boxShadow: const [
          BoxShadow(color: AppColors.cardShadow, blurRadius: 6, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image / Emoji visual area ─────────────────────────────────
          Expanded(
            child: _buildProductVisual(p),
          ),
          // ── Details & Action area ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: isOutOfStock ? AppColors.inkMuted : AppColors.ink,
                          decoration: isOutOfStock ? TextDecoration.lineThrough : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatPrice(p.price),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [const FontFeature.tabularFigures()],
                          color: isOutOfStock ? AppColors.inkMuted : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // ── Add to Cart Button ─────────────────────────────────
                AnimatedScale(
                  scale: _pressed ? 0.88 : 1.0,
                  duration: const Duration(milliseconds: 100),
                  curve: Curves.easeInOut,
                  child: GestureDetector(
                    onTap: _onAdd,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isOutOfStock ? const Color(0xFFF3F4F6) : AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: isOutOfStock
                            ? null
                            : const [
                                BoxShadow(color: AppColors.pinkShadow, blurRadius: 6, offset: Offset(0, 2)),
                              ],
                      ),
                      child: Icon(
                        isOutOfStock ? Icons.remove_shopping_cart_outlined : Icons.add_rounded,
                        color: isOutOfStock ? AppColors.inkMuted : Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
