import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/mpesa_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../sell/data/providers/cart_provider.dart';
import '../../settings/data/providers/tax_settings_provider.dart';
import '../../settings/data/providers/payment_methods_provider.dart';
import '../../sell/domain/cart_item.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  PaymentMethod _payment = PaymentMethod.cash;
  final _customerCtrl = TextEditingController();
  final _mpesaPhoneCtrl = TextEditingController();
  bool _processing = false;
  bool _stkWaiting = false;
  bool _stkCancelled = false;
  bool _success    = false;
  String _successTitle = 'Sale Complete';
  String _successSubtitle = 'Order recorded and ready for sync';

  @override
  void dispose() {
    _customerCtrl.dispose();
    _mpesaPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendStkPushAndComplete() async {
    final normalized = MpesaService.normalizeKenyanPhone(_mpesaPhoneCtrl.text);
    if (normalized == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Enter a valid Kenyan phone number (e.g. 0712345678)',
            style: GoogleFonts.inter(),
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final total = ref.read(cartProvider.notifier).total;
    setState(() {
      _stkWaiting = true;
      _stkCancelled = false;
    });

    try {
      final checkoutRequestId = await MpesaService.initiateStkPush(
        phone254: normalized,
        amount: total,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'M-Pesa prompt sent to ${_mpesaPhoneCtrl.text.trim()}. Waiting for PIN...',
            style: GoogleFonts.inter(),
          ),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );

      final result = await MpesaService.pollStkStatus(
        checkoutRequestId: checkoutRequestId,
        isCancelled: () => _stkCancelled || !mounted,
      );

      if (!mounted) return;
      setState(() => _stkWaiting = false);

      if (result.isPaid) {
        await _completeSale();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message, style: GoogleFonts.inter()),
            backgroundColor: result.status == MpesaStkStatus.cancelled
                ? AppColors.warning
                : AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _stkWaiting = false);
      final errorText = e is StateError ? e.message : 'M-Pesa STK Push failed.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorText, style: GoogleFonts.inter()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openTab() async {
    var name = _customerCtrl.text.trim();
    if (name.isEmpty) {
      final ctrl = TextEditingController();
      final entered = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Open Tab',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18, color: ctx.inkColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter customer or table name so this tab is easy to trace:',
                style: GoogleFonts.inter(fontSize: 13, color: ctx.inkSecondaryColor),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                maxLength: 50,
                style: GoogleFonts.inter(color: ctx.inkColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g. Table 4 or John',
                  counterText: '',
                  filled: true,
                  fillColor: ctx.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: GoogleFonts.inter(color: ctx.inkSecondaryColor)),
            ),
            ElevatedButton(
              onPressed: () {
                final v = ctrl.text.trim();
                if (v.isNotEmpty) Navigator.of(ctx).pop(v);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save Tab'),
            ),
          ],
        ),
      );
      if (entered == null || entered.trim().isEmpty) return;
      name = entered.trim();
      _customerCtrl.text = name;
    }

    setState(() => _processing = true);
    try {
      await ref.read(cartProvider.notifier).openTab(customerName: name);
      HapticFeedback.mediumImpact();
      setState(() {
        _processing = false;
        _successTitle = 'Tab Opened';
        _successSubtitle = 'Saved under "$name" in Open Tabs';
        _success = true;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _processing = false);
      if (mounted) {
        final errorText = e is StateError ? e.message : 'Could not open tab. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorText, style: GoogleFonts.inter()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _addToExistingTab() async {
    final tab = ref.read(activeTabProvider);
    if (tab == null) return;

    setState(() => _processing = true);
    try {
      await ref.read(cartProvider.notifier).addToActiveTab(tab);
      HapticFeedback.mediumImpact();
      setState(() {
        _processing = false;
        _successTitle = 'Items Added to Tab';
        _successSubtitle = 'Updated ${tab.customerName ?? tab.orderNumber}';
        _success = true;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _processing = false);
      if (mounted) {
        final errorText = e is StateError ? e.message : 'Failed to update tab.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorText, style: GoogleFonts.inter()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _completeSale() async {
    setState(() => _processing = true);
    try {
      await ref.read(cartProvider.notifier).completeSale(
        payment: _payment,
        customerName: _customerCtrl.text.trim().isEmpty ? null : _customerCtrl.text.trim(),
      );
      HapticFeedback.mediumImpact(); // Vibration on sale completion
      setState(() {
        _processing = false;
        _successTitle = 'Sale Complete';
        _successSubtitle = 'Order recorded and ready for sync';
        _success = true;
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _processing = false);
      if (mounted) {
        final errorText = e is StateError ? e.message : 'Sale failed. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorText, style: GoogleFonts.inter()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart                 = ref.watch(cartProvider);
    final activeTab            = ref.watch(activeTabProvider);
    final isTaxEnabled         = ref.watch(taxEnabledProvider);
    final taxRate              = ref.watch(taxRateProvider);
    final activePaymentMethods = ref.watch(paymentMethodsProvider).activeMethods;
    final notifier             = ref.read(cartProvider.notifier);

    if (_success) return _SuccessOverlay(title: _successTitle, subtitle: _successSubtitle);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          'Review Order',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18, letterSpacing: -0.3, color: context.inkColor),
        ),
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.inkColor, size: 18),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (cart.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clear(),
              child: Text(
                'Clear All',
                style: GoogleFonts.inter(color: AppColors.error, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
        ],
      ),
      body: cart.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                  decoration: BoxDecoration(
                    color: context.accentTintBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.cardBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.borderColor),
                        ),
                        child: const Icon(Icons.shopping_bag_outlined, size: 28, color: AppColors.primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Your cart is empty',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: context.inkColor, fontSize: 17, letterSpacing: -0.3),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add food, drinks, or cocktails to begin checkout.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 13, color: context.inkSecondaryColor),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 16),
                        label: Text('Browse Menu', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ...cart.map((item) => _CartItemRow(item: item)),
                      const SizedBox(height: 16),
                      _OrderTotals(
                        subtotal: notifier.subtotal,
                        tax: notifier.tax,
                        taxRate: taxRate,
                        total: notifier.total,
                        isTaxEnabled: isTaxEnabled,
                      ),
                      const SizedBox(height: 16),
                      if (activeTab == null) ...[
                        _PaymentSelector(
                          selected: _payment,
                          availableMethods: activePaymentMethods,
                          onChanged: (m) => setState(() => _payment = m),
                        ),
                        if (_payment == PaymentMethod.mpesa) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.phone_android_rounded, size: 18, color: AppColors.success),
                                  const SizedBox(width: 6),
                                  Text(
                                    'M-Pesa STK Push (Optional)',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: context.inkColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _mpesaPhoneCtrl,
                                keyboardType: TextInputType.phone,
                                enabled: !_stkWaiting && !_processing,
                                style: GoogleFonts.inter(fontSize: 14, color: context.inkColor),
                                decoration: InputDecoration(
                                  hintText: 'Customer phone (e.g. 0712345678)',
                                  hintStyle: GoogleFonts.inter(fontSize: 13, color: context.inkMutedColor),
                                  prefixIcon: Icon(Icons.dialpad_rounded, size: 18, color: context.inkMutedColor),
                                  filled: true,
                                  fillColor: context.elevatedBg,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: context.borderColor),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: context.borderColor),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (_stkWaiting)
                                Row(
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.success),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Waiting for customer M-Pesa PIN...',
                                        style: GoogleFonts.inter(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: context.inkColor,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => setState(() => _stkCancelled = true),
                                      child: Text(
                                        'Cancel',
                                        style: GoogleFonts.inter(color: AppColors.error, fontWeight: FontWeight.w600, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _processing ? null : _sendStkPushAndComplete,
                                    icon: const Icon(Icons.send_to_mobile_rounded, size: 18),
                                    label: Text(
                                      'Send STK Prompt • ${formatPrice(notifier.total)}',
                                      style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.success,
                                      side: const BorderSide(color: AppColors.success),
                                      padding: const EdgeInsets.symmetric(vertical: 11),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (activeTab == null)
                        TextField(
                          controller: _customerCtrl,
                          maxLength: 50,
                          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                          textAlignVertical: TextAlignVertical.center,
                          style: GoogleFonts.inter(fontSize: 14, color: context.inkColor),
                          decoration: InputDecoration(
                            hintText: 'Customer / Table name (required for Open Tab)',
                            hintStyle: GoogleFonts.inter(fontSize: 14, color: context.inkMutedColor),
                            prefixIcon: Icon(Icons.person_outline_rounded, color: context.inkMutedColor, size: 20),
                            filled: true,
                            fillColor: context.cardBg,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: context.borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: context.borderColor),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: activeTab != null
                      ? ElevatedButton(
                          onPressed: _processing ? null : _addToExistingTab,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 54),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: _processing
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.add_circle_outline_rounded, size: 20),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Add to ${activeTab.customerName ?? activeTab.orderNumber} • ${formatPrice(notifier.total)}',
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              onPressed: _processing ? null : _completeSale,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 54),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                              child: _processing
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.check_circle_outline_rounded, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Complete Sale • ${formatPrice(notifier.total)}',
                                          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _processing || _stkWaiting ? null : _openTab,
                              icon: const Icon(Icons.receipt_long_rounded, size: 18),
                              label: Text(
                                'Open Tab (Save Bill)',
                                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                minimumSize: const Size(double.infinity, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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

// ── Cart item row ─────────────────────────────────────────────────────────────
class _CartItemRow extends ConsumerWidget {
  final CartItem item;
  const _CartItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cartProvider.notifier);
    return Dismissible(
      key: ValueKey(item.productId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => notifier.remove(item.productId),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderColor),
          boxShadow: const [
            BoxShadow(color: AppColors.cardShadow, blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: context.accentTintBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.subtleBorderColor),
              ),
              child: Center(
                child: Text(
                  AppColors.categoryEmoji(''),
                  style: const TextStyle(fontSize: 20),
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
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, letterSpacing: -0.2, color: context.inkColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatPrice(item.unitPrice),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontFeatures: [const FontFeature.tabularFigures()],
                      color: context.inkSecondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            // Stepper controls
            Row(
              children: [
                _StepBtn(
                  icon: Icons.remove_rounded,
                  onTap: () => notifier.decrement(item.productId),
                ),
                SizedBox(
                  width: 32,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Text(
                      '${item.quantity}',
                      key: ValueKey(item.quantity),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        fontFeatures: [const FontFeature.tabularFigures()],
                        color: context.inkColor,
                      ),
                    ),
                  ),
                ),
                _StepBtn(
                  icon: Icons.add_rounded,
                  enabled: item.quantity < item.maxStock,
                  onTap: () {
                    final ok = notifier.increment(item.productId);
                    if (!ok) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Cannot add more: only ${item.maxStock} in stock'),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(width: 12),
            Text(
              formatPrice(item.lineTotal),
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                fontFeatures: [const FontFeature.tabularFigures()],
                color: context.inkColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  const _StepBtn({required this.icon, required this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: enabled ? onTap : null,
    child: Opacity(
      opacity: enabled ? 1.0 : 0.35,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: context.scaffoldBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.borderColor),
        ),
        child: Icon(icon, color: context.inkColor, size: 15),
      ),
    ),
  );
}

// ── Order totals ──────────────────────────────────────────────────────────────
class _OrderTotals extends StatelessWidget {
  final double subtotal, tax, total, taxRate;
  final bool isTaxEnabled;
  const _OrderTotals({
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.taxRate,
    this.isTaxEnabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final rateLabel = taxRate % 1 == 0 ? taxRate.toInt().toString() : taxRate.toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
        boxShadow: const [
          BoxShadow(color: AppColors.cardShadow, blurRadius: 6, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        children: [
          _rowItem(context, 'Subtotal', formatPrice(subtotal), bold: false),
          if (isTaxEnabled && tax > 0) ...[
            const SizedBox(height: 8),
            _rowItem(context, 'VAT ($rateLabel%)', formatPrice(tax), bold: false),
          ],
          Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: context.subtleBorderColor)),
          _rowItem(context, 'Total', formatPrice(total), bold: true, color: AppColors.primary),
        ],
      ),
    );
  }

  Widget _rowItem(BuildContext context, String label, String value, {bool bold = false, Color? color}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: GoogleFonts.inter(
          fontSize: bold ? 15 : 13,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: bold ? context.inkColor : context.inkSecondaryColor,
        ),
      ),
      Text(
        value,
        style: GoogleFonts.inter(
          fontSize: bold ? 18 : 14,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          fontFeatures: [const FontFeature.tabularFigures()],
          color: color ?? context.inkColor,
        ),
      ),
    ],
  );
}

// ── Payment method selector ───────────────────────────────────────────────────
class _PaymentSelector extends StatelessWidget {
  final PaymentMethod selected;
  final List<PaymentMethod> availableMethods;
  final ValueChanged<PaymentMethod> onChanged;
  const _PaymentSelector({
    required this.selected,
    required this.availableMethods,
    required this.onChanged,
  });

  IconData _iconForMethod(PaymentMethod method) => switch (method) {
    PaymentMethod.cash  => Icons.payments_outlined,
    PaymentMethod.mpesa => Icons.phone_android_rounded,
    PaymentMethod.card  => Icons.credit_card_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final methods = availableMethods.isNotEmpty ? availableMethods : PaymentMethod.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: -0.2, color: context.inkColor),
        ),
        const SizedBox(height: 10),
        Row(
          children: methods.map((m) {
            final isSel = m == selected;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(m),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: EdgeInsets.only(right: m != methods.last ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSel ? context.accentTintBg : context.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSel ? AppColors.primary : context.borderColor,
                      width: isSel ? 1.5 : 1,
                    ),
                    boxShadow: const [
                      BoxShadow(color: AppColors.cardShadow, blurRadius: 4, offset: Offset(0, 1)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _iconForMethod(m),
                        size: 22,
                        color: isSel ? AppColors.primary : context.inkSecondaryColor,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        m.label,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          color: isSel ? AppColors.primary : context.inkSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── Success overlay ───────────────────────────────────────────────────────────
class _SuccessOverlay extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SuccessOverlay({
    this.title = 'Sale Complete',
    this.subtitle = 'Order recorded and ready for sync',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 48),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: context.inkColor),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: GoogleFonts.inter(fontSize: 14, color: context.inkSecondaryColor),
            ),
          ],
        ),
      ),
    );
  }
}
