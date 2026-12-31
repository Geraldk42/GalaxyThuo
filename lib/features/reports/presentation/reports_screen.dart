import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/sync_indicator.dart';
import '../data/providers/expenses_provider.dart';
import '../data/providers/reports_provider.dart';
import '../data/services/reports_export_service.dart';
import 'widgets/kpi_card.dart';
import 'widgets/profit_calculator_card.dart';
import 'widgets/sales_by_category_chart.dart';
import 'widgets/top_products_list.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  void _showExportModal(
    BuildContext context,
    ReportSummary summary,
    DateRangeFilter range,
    String periodLabel,
    ProfitSummary profit,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: ctx.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderHairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Export Sales Report',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.ink,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              profit.totalExpenses > 0
                  ? 'Period: $periodLabel • Sales: KES ${summary.totalRevenue.toStringAsFixed(2)} • Net: KES ${profit.netProfit.toStringAsFixed(2)}'
                  : 'Period: $periodLabel • KES ${summary.totalRevenue.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.inkSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.table_chart_outlined, color: Color(0xFF2E7D32), size: 22),
              ),
              title: Text(
                'Export as CSV (Excel)',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.ink),
              ),
              subtitle: Text(
                'Spreadsheet with itemized metrics & category breakdown',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.inkTertiary),
              onTap: () async {
                Navigator.of(ctx).pop();
                await ReportsExportService.shareCsv(
                  summary: summary,
                  range: range,
                  customPeriodLabel: periodLabel,
                  profit: profit,
                );
              },
            ),
            const Divider(height: 24, thickness: 0.5, color: AppColors.borderHairline),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.blushCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderHairline),
                ),
                child: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 22),
              ),
              title: Text(
                'Print / Save PDF Report',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.ink),
              ),
              subtitle: Text(
                'Formatted executive sales summary sheet',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.inkSecondary),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.inkTertiary),
              onTap: () async {
                Navigator.of(ctx).pop();
                await ReportsExportService.printPdfReport(
                  summary: summary,
                  range: range,
                  customPeriodLabel: periodLabel,
                  profit: profit,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeRange = ref.watch(reportsDateRangeProvider);
    final customDate = ref.watch(reportsCustomDateProvider);
    final summaryAsync = ref.watch(reportsSummaryProvider);

    final periodLabel = activeRange == DateRangeFilter.customDate
        ? DateFormat('dd MMM yyyy').format(customDate)
        : activeRange.label;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Sales & Reports',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: context.inkColor,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          summaryAsync.maybeWhen(
            data: (summary) {
              final profit = ref.watch(profitCalculationProvider);
              return IconButton(
                icon: Icon(Icons.ios_share_rounded, color: context.inkColor, size: 20),
                tooltip: 'Export Report',
                onPressed: () => _showExportModal(context, summary, activeRange, periodLabel, profit),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: SyncIndicator()),
          ),
        ],
      ),
      body: Column(
        children: [
          // Time range filter row (Dynamic Apple Segmented Selector)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: context.elevatedBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;

                  return Row(
                    children: DateRangeFilter.values.map((range) {
                      final isSelected = activeRange == range;
                      final isCustom = range == DateRangeFilter.customDate;

                      final String labelText;
                      if (isCustom) {
                        labelText = isSelected
                            ? DateFormat('dd MMM').format(customDate)
                            : 'Date';
                      } else {
                        labelText = switch (range) {
                          DateRangeFilter.today => 'Today',
                          DateRangeFilter.thisWeek => availableWidth >= 390 ? 'This Week' : 'Week',
                          DateRangeFilter.thisMonth => availableWidth >= 390 ? 'This Month' : 'Month',
                          DateRangeFilter.allTime => availableWidth >= 390 ? 'All Time' : 'All',
                          DateRangeFilter.customDate => 'Date',
                        };
                      }

                      return Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            if (isCustom) {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: customDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: const ColorScheme.light(
                                        primary: AppColors.primary,
                                        onPrimary: Colors.white,
                                        onSurface: AppColors.ink,
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );
                              if (picked != null) {
                                ref.read(reportsCustomDateProvider.notifier).state = picked;
                                ref.read(reportsDateRangeProvider.notifier).state = DateRangeFilter.customDate;
                              }
                            } else {
                              ref.read(reportsDateRangeProvider.notifier).state = range;
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected ? context.cardBg : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.08),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1.5),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isCustom) ...[
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 11,
                                        color: isSelected ? context.inkColor : context.inkSecondaryColor,
                                      ),
                                      const SizedBox(width: 3),
                                    ],
                                    Text(
                                      labelText,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                        color: isSelected ? context.inkColor : context.inkSecondaryColor,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),

          // Main scrollable report content
          Expanded(
            child: summaryAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
              ),
              error: (err, _) => Center(
                child: Text('Error loading reports: $err', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
              ),
              data: (summary) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(reportsSummaryProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      // 1. Signature Rose-Pink Gradient Hero Card (Total Revenue)
                      KpiCard(
                        title: periodLabel,
                        value: formatPrice(summary.totalRevenue),
                        subtitle: '${summary.totalOrders} total sales • Avg order value ${formatPrice(summary.averageOrderValue)}',
                        icon: Icons.payments_outlined,
                        isPrimary: true,
                      ),

                      const SizedBox(height: 12),

                      // 2. Secondary Metrics Row (Orders, Avg Order Value, Items Sold)
                      Row(
                        children: [
                          Expanded(
                            child: KpiCard(
                              title: 'Orders',
                              value: '${summary.totalOrders}',
                              subtitle: 'Transactions',
                              icon: Icons.receipt_long_outlined,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: KpiCard(
                              title: 'Avg Order Value',
                              value: formatPrice(summary.averageOrderValue),
                              subtitle: 'Per order',
                              icon: Icons.trending_up_rounded,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: KpiCard(
                              title: 'Units Sold',
                              value: '${summary.totalItemsSold}',
                              subtitle: 'Items total',
                              icon: Icons.inventory_2_outlined,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // 3. GK42 Profit & Operating Margin Calculator
                      const ProfitCalculatorCard(),

                      const SizedBox(height: 16),

                      // 4. Payment Distribution Card
                      _buildPaymentBreakdown(context, summary),

                      const SizedBox(height: 16),

                      // 5. Shift, Open Tabs & Voids Summary
                      if (summary.openTabsCount > 0 ||
                          summary.voidedCount > 0 ||
                          summary.cashierSummaries.isNotEmpty) ...[
                        _buildShiftAndTabsCard(context, summary),
                        const SizedBox(height: 16),
                      ],

                      // 6. Sales by Category Chart
                      SalesByCategoryChart(
                        categoryTotals: summary.categoryTotals,
                      ),

                      const SizedBox(height: 16),

                      // 5. Top Best Sellers
                      TopProductsList(
                        products: summary.topProducts,
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftAndTabsCard(BuildContext context, ReportSummary summary) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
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
          Text(
            'Shift & Tabs Summary',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: context.inkColor,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.accentTintBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Open Tabs (${summary.openTabsCount})',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.inkSecondaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatPrice(summary.openTabsTotal),
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.elevatedBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Voided (${summary.voidedCount})',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.inkSecondaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatPrice(summary.voidedTotal),
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: summary.voidedCount > 0 ? AppColors.error : context.inkMutedColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (summary.cashierSummaries.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: context.subtleBorderColor),
            const SizedBox(height: 12),
            Text(
              'Paid Sales by Staff',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.inkSecondaryColor,
              ),
            ),
            const SizedBox(height: 8),
            ...summary.cashierSummaries.map(
              (c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${c.cashierName} (${c.orderCount})',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.inkColor,
                      ),
                    ),
                    Text(
                      formatPrice(c.totalRevenue),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.inkColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentBreakdown(BuildContext context, ReportSummary summary) {
    final total = summary.totalRevenue;
    final cashPct = total > 0 ? (summary.cashTotal / total) : 0.0;
    final mpesaPct = total > 0 ? (summary.mpesaTotal / total) : 0.0;
    final cardPct = total > 0 ? (summary.cardTotal / total) : 0.0;

    const cashColor = Color(0xFF636366); // Apple Cash Slate
    const mpesaColor = Color(0xFF10B981); // Apple Emerald
    const cardColor = Color(0xFF007AFF); // Apple System Blue

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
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
                'Payment Distribution',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: context.inkColor,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                formatPrice(total),
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: context.inkColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Multi-color proportional segmented track
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? Container(color: const Color(0xFFE5E5EA))
                  : Row(
                      children: [
                        if (cashPct > 0)
                          Expanded(
                            flex: (cashPct * 100).round(),
                            child: Container(color: cashColor),
                          ),
                        if (mpesaPct > 0)
                          Expanded(
                            flex: (mpesaPct * 100).round(),
                            child: Container(color: mpesaColor),
                          ),
                        if (cardPct > 0)
                          Expanded(
                            flex: (cardPct * 100).round(),
                            child: Container(color: cardColor),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Legend / Breakdown List
          Row(
            children: [
              Expanded(
                child: _buildPaymentLegendItem(
                  'Cash',
                  summary.cashTotal,
                  cashPct,
                  cashColor,
                  Icons.payments_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildPaymentLegendItem(
                  'M-Pesa',
                  summary.mpesaTotal,
                  mpesaPct,
                  mpesaColor,
                  Icons.phone_android_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildPaymentLegendItem(
                  'Card',
                  summary.cardTotal,
                  cardPct,
                  cardColor,
                  Icons.credit_card_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentLegendItem(
    String label,
    double amount,
    double pct,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatPrice(amount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${(pct * 100).toStringAsFixed(1)}%',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.inkTertiary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
