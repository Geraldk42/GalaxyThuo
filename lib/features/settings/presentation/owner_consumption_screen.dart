import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_brand.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/services/audit_printer_service.dart';
import '../../../core/services/biometric_auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../products/data/providers/product_management_provider.dart';

class OwnerConsumptionScreen extends ConsumerStatefulWidget {
  const OwnerConsumptionScreen({super.key});

  @override
  ConsumerState<OwnerConsumptionScreen> createState() => _OwnerConsumptionScreenState();
}

class _OwnerConsumptionScreenState extends ConsumerState<OwnerConsumptionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _selectedShopId;
  String? _selectedProductId;
  int _quantity = 1;
  String _reason = 'Owner Personal Use';
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  static const _reasons = [
    'Owner Personal Use',
    'Hospitality / Tasting',
    'Staff Meal / Drink',
    'Damaged / Spoilage',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<String?> _authorizeOwner() async {
    final bioResult = await BiometricAuthService.authenticate(
      reason: 'Authenticate as Store Owner to record stock consumption',
    );
    if (bioResult == BiometricOutcome.authenticated) {
      return 'biometric';
    }
    if (!mounted) return null;

    // Fallback to Store Owner PIN verification
    final pinCtrl = TextEditingController();
    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.verified_user_outlined, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              'Owner PIN Verification',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: ctx.inkColor),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bioResult == BiometricOutcome.unavailable
                  ? 'Biometrics not available on this device. Enter your 4-digit Store Owner PIN to authorize:'
                  : 'Enter your 4-digit Store Owner PIN to authorize:',
              style: GoogleFonts.inter(fontSize: 13, color: ctx.inkSecondaryColor),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '••••',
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
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = ref.read(currentStaffProvider.notifier).verifyOwnerPin(pinCtrl.text.trim());
              Navigator.of(ctx).pop(ok);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Authorize'),
          ),
        ],
      ),
    );

    if (verified == true) return 'owner_pin';
    if (verified == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid Store Owner PIN'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.inkColor, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Owner Stock Consumption',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.inkColor,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Print / Export Audit Report',
            icon: Icon(Icons.print_outlined, color: context.inkColor),
            onSelected: (action) async {
              final items = ref.read(stockConsumptionsProvider).value ?? [];
              if (items.isEmpty) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No consumption records to print')),
                  );
                }
                return;
              }
              final businessName =
                  ref.read(storeProfileProvider).value?.businessName ?? AppBrand.defaultShopName;
              final actor = ref.read(currentStaffProvider).name;
              if (action == 'share') {
                final bytes = await AuditPrinterService.generateConsumptionAuditReportPdf(
                  consumptions: items,
                  businessName: businessName,
                  generatedBy: actor,
                  isThermal: false,
                );
                if (context.mounted) {
                  await AuditPrinterService.sharePdf(context, bytes, 'Owner_Consumption_Audit.pdf');
                }
              } else {
                final bytes = await AuditPrinterService.generateConsumptionAuditReportPdf(
                  consumptions: items,
                  businessName: businessName,
                  generatedBy: actor,
                  isThermal: action == 'thermal',
                );
                if (context.mounted) {
                  await AuditPrinterService.printPdf(
                      context, bytes, 'Owner_Consumption_Audit.pdf');
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'a4', child: Text('Print A4 Audit Report')),
              PopupMenuItem(value: 'thermal', child: Text('Print Thermal Receipt')),
              PopupMenuItem(value: 'share', child: Text('Share Audit PDF')),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: context.inkSecondaryColor,
          indicatorColor: AppColors.primary,
          labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(text: 'Record Usage'),
            Tab(text: 'Audit Trail'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecordTab(),
          _buildAuditTab(),
        ],
      ),
    );
  }

  Widget _buildRecordTab() {
    final shops = ref.watch(shopsProvider).value ?? [];
    final activeShopId = ref.watch(activeShopIdProvider);
    final products = ref.watch(allManagedProductsProvider).value ?? [];
    final allInv = ref.watch(allShopInventoryProvider).value ?? [];

    _selectedShopId ??= activeShopId;
    if (_selectedProductId == null && products.isNotEmpty) {
      _selectedProductId = products.first.id;
    }

    int stockInSelected(String? prodId) {
      if (prodId == null || _selectedShopId == null) return 0;
      final inv = allInv
          .where((i) => i.shopId == _selectedShopId && i.productId == prodId)
          .firstOrNull;
      if (inv != null) return inv.stockQuantity;
      return products.where((p) => p.id == prodId).firstOrNull?.stockQuantity ?? 0;
    }

    final selectedProduct = products.where((p) => p.id == _selectedProductId).firstOrNull;
    final available = stockInSelected(_selectedProductId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.fingerprint_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Log Personal / Owner Stock Use',
                      style: GoogleFonts.inter(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: context.inkColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Deducts from shop inventory and creates a verified audit entry using biometrics or your Owner PIN.',
                style: GoogleFonts.inter(fontSize: 12.5, color: context.inkSecondaryColor),
              ),
              const SizedBox(height: 16),

              if (shops.isNotEmpty) ...[
                _label('Shop'),
                DropdownButtonFormField<String>(
                  initialValue: shops.any((s) => s.id == _selectedShopId) ? _selectedShopId : shops.first.id,
                  decoration: _inputDec(),
                  dropdownColor: context.cardBg,
                  items: shops
                      .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedShopId = v),
                ),
                const SizedBox(height: 14),
              ],

              _label('Product from Catalogue'),
              DropdownButtonFormField<String>(
                initialValue: products.any((p) => p.id == _selectedProductId) ? _selectedProductId : null,
                decoration: _inputDec(),
                dropdownColor: context.cardBg,
                isExpanded: true,
                items: products
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.name} (Stock: ${stockInSelected(p.id)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedProductId = v),
              ),
              const SizedBox(height: 14),

              _label('Quantity (Available: $available)'),
              Row(
                children: [
                  IconButton(
                    onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    icon: Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: context.elevatedBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_quantity',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.inkColor,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _quantity < available ? () => setState(() => _quantity++) : null,
                    icon: Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                  ),
                  Spacer(),
                  if (selectedProduct != null)
                    Text(
                      'Value: ${formatPrice(selectedProduct.price * _quantity)}',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              _label('Reason'),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                decoration: _inputDec(),
                dropdownColor: context.cardBg,
                items: _reasons
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _reason = v);
                },
              ),
              const SizedBox(height: 14),

              _label('Notes (Optional)'),
              TextField(
                controller: _notesController,
                style: GoogleFonts.inter(color: context.inkColor),
                decoration: _inputDec(hint: 'Add context for audit log...'),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting || selectedProduct == null || available <= 0
                      ? null
                      : () async {
                          final authMethod = await _authorizeOwner();
                          if (authMethod == null) return;

                          setState(() => _isSubmitting = true);
                          try {
                            final shop = shops.firstWhere(
                              (s) => s.id == _selectedShopId,
                              orElse: () => shops.first,
                            );
                            await ref.read(multiShopControllerProvider).recordConsumption(
                                  shop: shop,
                                  productId: selectedProduct.id,
                                  productName: selectedProduct.name,
                                  quantity: _quantity,
                                  unitPrice: selectedProduct.price,
                                  reason: _reason,
                                  authMethod: authMethod,
                                  notes: _notesController.text.trim(),
                                );
                            _notesController.clear();
                            setState(() => _quantity = 1);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Recorded ${selectedProduct.name} consumption ($authMethod)',
                                  ),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                        },
                  icon: Icon(Icons.fingerprint_rounded, size: 20),
                  label: Text(
                    _isSubmitting ? 'Recording...' : 'Authorize & Deduct Stock',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuditTab() {
    final consumptionsAsync = ref.watch(stockConsumptionsProvider);

    return consumptionsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => Center(child: Text('Error loading audit log: $e')),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Text(
              'No owner stock consumption recorded yet.',
              style: GoogleFonts.inter(color: context.inkSecondaryColor),
            ),
          );
        }

        final totalValue = items.fold<double>(0.0, (s, c) => s + c.totalValue);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: EdgeInsets.all(14),
              margin: EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: context.accentTintBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Consumed Value (${items.length} entries)',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: context.inkColor,
                    ),
                  ),
                  Text(
                    formatPrice(totalValue),
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            ...items.map((c) {
              final isBio = c.authMethod == 'biometric';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('dd MMM yyyy • hh:mm a').format(c.createdAt),
                          style: GoogleFonts.inter(fontSize: 11.5, color: context.inkMutedColor),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: (isBio ? AppColors.success : AppColors.primary).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isBio ? Icons.fingerprint_rounded : Icons.pin_outlined,
                                    size: 12,
                                    color: isBio ? AppColors.success : AppColors.primary,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    isBio ? 'Biometric' : 'Owner PIN',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: isBio ? AppColors.success : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Print Voucher',
                              icon: Icon(Icons.print_outlined, size: 18, color: context.inkSecondaryColor),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              onSelected: (mode) async {
                                final businessName =
                                    ref.read(storeProfileProvider).value?.businessName ??
                                        AppBrand.defaultShopName;
                                if (mode == 'share') {
                                  final bytes = await AuditPrinterService.generateConsumptionVoucherPdf(
                                    consumption: c,
                                    businessName: businessName,
                                    isThermal: false,
                                  );
                                  if (mounted) {
                                    await AuditPrinterService.sharePdf(
                                        context, bytes, 'Consumption_${c.id}.pdf');
                                  }
                                } else {
                                  final bytes = await AuditPrinterService.generateConsumptionVoucherPdf(
                                    consumption: c,
                                    businessName: businessName,
                                    isThermal: mode == 'thermal',
                                  );
                                  if (mounted) {
                                    await AuditPrinterService.printPdf(
                                        context, bytes, 'Consumption_${c.id}.pdf');
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'thermal', child: Text('Print Thermal Voucher')),
                                PopupMenuItem(value: 'a4', child: Text('Print A4 Document')),
                                PopupMenuItem(value: 'share', child: Text('Share PDF')),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${c.quantity} × ${c.productName}',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: context.inkColor,
                            ),
                          ),
                        ),
                        Text(
                          formatPrice(c.totalValue),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${c.shopName} • ${c.reason} • By ${c.consumedByName}',
                      style: GoogleFonts.inter(fontSize: 12, color: context.inkSecondaryColor),
                    ),
                    if (c.notes != null && c.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Note: ${c.notes}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: context.inkMutedColor,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: context.inkSecondaryColor,
          ),
        ),
      );

  InputDecoration _inputDec({String? hint}) => InputDecoration(
        hintText: hint,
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
      );
}
