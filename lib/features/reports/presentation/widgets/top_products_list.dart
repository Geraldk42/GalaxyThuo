import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/providers/reports_provider.dart';

class TopProductsList extends StatelessWidget {
  final List<TopProductItem> products;

  const TopProductsList({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: AppColors.blushCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFBCFE8)),
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFBCFE8)),
              ),
              child: const Icon(Icons.cake_outlined, size: 22, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            Text(
              'No sweets sold in this period yet',
              style: GoogleFonts.inter(color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Best sellers will be ranked here once orders are rung up.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final maxVolume = products.isNotEmpty ? products.first.quantity : 1;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Top Best Sellers',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.ink,
                  letterSpacing: -0.3,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.borderHairline),
                ),
                child: Text(
                  'By Volume',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.inkSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            separatorBuilder: (_, _) => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, thickness: 0.5, color: AppColors.borderHairline),
            ),
            itemBuilder: (context, index) {
              final item = products[index];
              final rank = index + 1;
              final isTop3 = rank <= 3;
              final volumeRatio = maxVolume > 0 ? (item.quantity / maxVolume).clamp(0.05, 1.0) : 0.0;

              final categoryEmoji = switch (item.category) {
                'candy' => '🍬',
                'ice_cream' => '🍦',
                'cake' => '🎂',
                'soft_drink' => '🥤',
                _ => '🍭',
              };

              return Row(
                children: [
                  // Minimalist Numeric Rank Badge
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isTop3 ? (rank == 1 ? AppColors.primary : const Color(0xFF2C2C2E)) : AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: isTop3 ? null : Border.all(color: AppColors.borderHairline),
                    ),
                    child: Text(
                      '$rank',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isTop3 ? Colors.white : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Category Icon
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderHairline),
                    ),
                    child: Text(categoryEmoji, style: const TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 12),

                  // Name & Volume Bar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(
                              width: 60,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: LinearProgressIndicator(
                                  value: volumeRatio,
                                  minHeight: 4,
                                  backgroundColor: const Color(0xFFE5E5EA),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isTop3 ? AppColors.primary : const Color(0xFF8E8E93),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${item.quantity} sold',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Total Revenue
                  Text(
                    formatPrice(item.totalRevenue),
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: -0.3,
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
