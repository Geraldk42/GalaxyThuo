import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/providers/products_provider.dart';

class CategoryFilterRow extends ConsumerWidget {
  const CategoryFilterRow({super.key});

  static String _categoryLabel(ProductCategory cat, double availableWidth) {
    if (cat == ProductCategory.softDrink && availableWidth < 430) {
      return 'Drinks';
    }
    return cat.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final categories = ProductCategory.values;

        // If screen is wider than 310dp (covers 100% of standard & 6.7" phones + tablets),
        // fit all categories dynamically in a single unscrollable row so nothing is hidden.
        if (availableWidth >= 310) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 38,
              child: Row(
                children: categories.map((cat) {
                  final isSelected = cat == selected;
                  final isLast = cat == categories.last;
                  final label = _categoryLabel(cat, availableWidth);

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: isLast ? 0 : 5),
                      child: GestureDetector(
                        onTap: () {
                          if (!isSelected) {
                            ref.read(selectedCategoryProvider.notifier).state = cat;
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeInOut,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(19),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.borderHairline,
                              width: 1,
                            ),
                            boxShadow: isSelected
                                ? const [
                                    BoxShadow(
                                      color: AppColors.pinkShadow,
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: isSelected ? Colors.white : AppColors.inkSecondary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        }

        // Micro-screens fallback (< 310dp)
        return SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: categories.map((cat) {
              final isSelected = cat == selected;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () {
                    if (!isSelected) {
                      ref.read(selectedCategoryProvider.notifier).state = cat;
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.borderHairline,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        cat.label,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected ? Colors.white : AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
