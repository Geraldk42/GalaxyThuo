import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/providers/products_provider.dart';

class CategoryFilterRow extends ConsumerWidget {
  const CategoryFilterRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider);
    final allMetas = ref.watch(allCategoriesMetaProvider);
    final items = <(String?, String)>[
      (null, 'All'),
      ...allMetas.map((c) => (c.dbValue, c.label)),
    ];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselectedBg = isDark ? AppColors.darkSurface : Colors.white;
    final unselectedBorder = isDark ? AppColors.darkBorderHairline : AppColors.borderHairline;
    final unselectedText = isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (dbValue, label) = items[index];
          final isSelected = dbValue == selected;

          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                ref.read(selectedCategoryProvider.notifier).state = dbValue;
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : unselectedBg,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: isSelected ? AppColors.primary : unselectedBorder,
                  width: 1,
                ),
                boxShadow: isSelected
                    ? const [
                        BoxShadow(
                          color: AppColors.primaryShadow,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ]
                    : const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
              ),
              child: Text(
                label,
                maxLines: 1,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : unselectedText,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
