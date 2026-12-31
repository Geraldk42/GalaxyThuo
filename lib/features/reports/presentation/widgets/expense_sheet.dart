import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/providers/expenses_provider.dart';
import '../../data/providers/reports_provider.dart';

/// GK42 Apple Inset-Grouped Bottom Sheet for managing operating expenses
class ExpenseSheet extends ConsumerStatefulWidget {
  const ExpenseSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const ExpenseSheet(),
    );
  }

  @override
  ConsumerState<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<ExpenseSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _quickAmountController = TextEditingController();

  String _selectedCategory = 'inventory';
  bool _isItemizedMode = false;
  bool _isAdding = false;

  static const _categories = <String, ({String label, IconData icon})>{
    'inventory': (label: 'Stock / Ingredients', icon: Icons.inventory_2_outlined),
    'utilities': (label: 'Utilities', icon: Icons.bolt_outlined),
    'wages': (label: 'Wages / Labor', icon: Icons.people_outline_rounded),
    'transport': (label: 'Transport / Fuel', icon: Icons.local_shipping_outlined),
    'packaging': (label: 'Packaging', icon: Icons.takeout_dining_outlined),
    'other': (label: 'Other', icon: Icons.category_outlined),
  };

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _quickAmountController.dispose();
    super.dispose();
  }

  Future<void> _submitItemized(DateTime targetDate) async {
    final title = _titleController.text.trim();
    final amount = double.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0.0;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an amount greater than zero.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isAdding = true);
    await ref.read(expensesProvider.notifier).addExpense(
          title: title.isEmpty ? _categories[_selectedCategory]?.label ?? 'Expense' : title,
          amount: amount,
          category: _selectedCategory,
          date: targetDate,
        );

    _titleController.clear();
    _amountController.clear();
    setState(() => _isAdding = false);
  }

  Future<void> _saveQuickLumpSum(DateTime targetDate) async {
    final amount = double.tryParse(_quickAmountController.text.replaceAll(',', '').trim()) ?? 0.0;

    setState(() => _isAdding = true);
    await ref.read(expensesProvider.notifier).setQuickDailyExpense(
          amount: amount,
          date: targetDate,
        );
    setState(() => _isAdding = false);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(reportsDateRangeProvider);
    final customDate = ref.watch(reportsCustomDateProvider);
    final periodExpenses = ref.watch(periodExpensesProvider);

    final targetDate = range == DateRangeFilter.customDate ? customDate : DateTime.now();
    final dateDisplay = DateFormat('EEE, dd MMM yyyy').format(targetDate);

    final periodLabel = range == DateRangeFilter.customDate
        ? dateDisplay
        : range.label;

    return Container(
      decoration: BoxDecoration(
        color: context.scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 38,
              height: 4.5,
              decoration: BoxDecoration(
                color: AppColors.borderHairline,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppColors.blushCard,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Operating Expenses',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: AppColors.ink,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        periodLabel,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppColors.inkSecondary),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderHairline),

          // Segmented Toggle: Quick Entry vs Itemized
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Container(
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFEBEBF0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isItemizedMode = false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: !_isItemizedMode ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: !_isItemizedMode
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          'Quick Total',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: !_isItemizedMode ? FontWeight.w700 : FontWeight.w500,
                            color: !_isItemizedMode ? AppColors.ink : AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _isItemizedMode = true),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _isItemizedMode ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: _isItemizedMode
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          'Itemized (${periodExpenses.items.length})',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: _isItemizedMode ? FontWeight.w700 : FontWeight.w500,
                            color: _isItemizedMode ? AppColors.ink : AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Body Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: _isItemizedMode
                  ? _buildItemizedSection(context, periodExpenses, targetDate)
                  : _buildQuickTotalSection(context, periodExpenses, targetDate),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTotalSection(
    BuildContext context,
    PeriodExpenses periodExpenses,
    DateTime targetDate,
  ) {
    final currentTotal = periodExpenses.total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current Total for Period',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatPrice(currentTotal),
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Set Lump-Sum Amount (KES)',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _quickAmountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: currentTotal > 0 ? currentTotal.toStringAsFixed(2) : 'e.g. 1500',
                  hintStyle: GoogleFonts.inter(color: context.inkMutedColor, fontSize: 14),
                  filled: true,
                  fillColor: context.elevatedBg,
                  prefixIcon: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Text('KES', style: TextStyle(fontWeight: FontWeight.w700, color: context.inkColor)),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isAdding ? null : () => _saveQuickLumpSum(targetDate),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isAdding
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Update Total Expenses', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemizedSection(
    BuildContext context,
    PeriodExpenses periodExpenses,
    DateTime targetDate,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Entry Form Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderHairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Itemized Expense',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),

              // Title input
              TextField(
                controller: _titleController,
                style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Description / Item',
                  labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                  hintText: 'e.g. Bar Stock Restock',
                  hintStyle: GoogleFonts.inter(color: context.inkMutedColor),
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Amount input
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Amount (KES)',
                  labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                  hintText: '0.00',
                  hintStyle: GoogleFonts.inter(color: context.inkMutedColor),
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Category chips
              Text(
                'Category',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.entries.map((entry) {
                    final isSel = _selectedCategory == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        selected: isSel,
                        showCheckmark: false,
                        avatar: Icon(entry.value.icon, size: 14, color: isSel ? Colors.white : AppColors.inkSecondary),
                        label: Text(entry.value.label),
                        labelStyle: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: isSel ? FontWeight.w600 : FontWeight.w500,
                          color: isSel ? Colors.white : AppColors.ink,
                        ),
                        backgroundColor: AppColors.background,
                        selectedColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSel ? AppColors.primary : AppColors.borderHairline,
                          ),
                        ),
                        onSelected: (_) => setState(() => _selectedCategory = entry.key),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isAdding ? null : () => _submitItemized(targetDate),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isAdding
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('+ Add Expense Line Item', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Recorded Items List
        Text(
          'Recorded Items (${periodExpenses.items.length})',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.inkSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 8),

        if (periodExpenses.items.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderHairline),
            ),
            child: Text(
              'No expenses recorded for this period yet.',
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkMuted),
            ),
          )
        else
          ...periodExpenses.items.map((item) {
            final catMeta = _categories[item.category] ?? (label: 'Other', icon: Icons.category_outlined);

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(catMeta.icon, size: 18, color: AppColors.inkSecondary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${catMeta.label} • ${item.date}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatPrice(item.amount),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                    onPressed: () => ref.read(expensesProvider.notifier).deleteExpense(item.id),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
