import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/providers/expenses_provider.dart';
import '../../data/providers/reports_provider.dart';
import 'expense_sheet.dart';

/// GK42 Profit & Operating Margin Calculator Card
class ProfitCalculatorCard extends ConsumerWidget {
  const ProfitCalculatorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(reportsDateRangeProvider);
    final customDate = ref.watch(reportsCustomDateProvider);
    final profit = ref.watch(profitCalculationProvider);

    final periodLabel = range == DateRangeFilter.customDate
        ? DateFormat('dd MMM yyyy').format(customDate)
        : range.label;

    final hasExpenses = profit.totalExpenses > 0;
    final isProfitable = profit.netProfit >= 0;

    // Palette tokens according to GK42 Section 2
    final profitColor = profit.netProfit > 0
        ? const Color(0xFF10B981) // Emerald Green
        : profit.netProfit == 0
            ? const Color(0xFF6E6E73) // Slate
            : const Color(0xFFE11D48); // Rose Crimson

    final profitBg = profit.netProfit > 0
        ? const Color(0xFFE8F5E9)
        : profit.netProfit == 0
            ? const Color(0xFFF2F2F7)
            : const Color(0xFFFFF1F2);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline, width: 1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.blushCard,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.calculate_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profit & Margins',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '$periodLabel Performance',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => ExpenseSheet.show(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderHairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        hasExpenses ? Icons.edit_note_rounded : Icons.add_rounded,
                        size: 16,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hasExpenses ? 'Edit Expenses' : '+ Expenses',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.borderHairlineSubtle),
          const SizedBox(height: 16),

          // Equation Grid (Revenue - Expenses = Net Profit)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Gross Revenue
              Expanded(
                child: _buildMetricCol(
                  label: 'Gross Sales',
                  amount: formatPrice(profit.grossRevenue),
                  textColor: AppColors.ink,
                ),
              ),

              // Minus symbol
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  '−',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),

              // 2. Total Expenses
              Expanded(
                child: _buildMetricCol(
                  label: 'Expenses',
                  amount: formatPrice(profit.totalExpenses),
                  textColor: hasExpenses ? const Color(0xFFE11D48) : AppColors.inkMuted,
                  trailingBadge: hasExpenses ? '${profit.items.length}' : null,
                ),
              ),

              // Equal symbol
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  '=',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),

              // 3. Net Profit
              Expanded(
                child: _buildMetricCol(
                  label: 'Net Profit',
                  amount: formatPrice(profit.netProfit),
                  textColor: profitColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Bottom Profit Margin Banner / Status Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: profitBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: profitColor.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  profit.netProfit > 0
                      ? Icons.trending_up_rounded
                      : profit.netProfit == 0
                          ? Icons.horizontal_rule_rounded
                          : Icons.trending_down_rounded,
                  size: 18,
                  color: profitColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    !hasExpenses
                        ? 'Zero operational expenses logged for $periodLabel.'
                        : isProfitable
                            ? 'Operating Profit Margin: ${profit.profitMargin.toStringAsFixed(1)}%'
                            : 'Operating Deficit: ${profit.profitMargin.abs().toStringAsFixed(1)}% deficit',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: profitColor,
                    ),
                  ),
                ),
                if (!hasExpenses)
                  GestureDetector(
                    onTap: () => ExpenseSheet.show(context),
                    child: Text(
                      'Log Expenses',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                else
                  Text(
                    'Net ${formatPrice(profit.netProfit)}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: profitColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol({
    required String label,
    required String amount,
    required Color textColor,
    String? trailingBadge,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSecondary,
              ),
            ),
            if (trailingBadge != null) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  trailingBadge,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textColor,
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }
}
