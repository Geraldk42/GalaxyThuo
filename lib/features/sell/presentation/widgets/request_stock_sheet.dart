import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/models/shop_models.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../products/data/providers/product_management_provider.dart';

class RequestStockSheet extends ConsumerStatefulWidget {
  const RequestStockSheet({super.key});

  @override
  ConsumerState<RequestStockSheet> createState() => _RequestStockSheetState();
}

class _RequestStockSheetState extends ConsumerState<RequestStockSheet> {
  String? _fromShopId;
  String? _selectedProductId;
  final _qtyController = TextEditingController(text: '5');
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _qtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shops = ref.watch(shopsProvider).value ?? [];
    final activeShopId = ref.watch(activeShopIdProvider);
    final toShop = shops.where((s) => s.id == activeShopId).firstOrNull;
    final otherShops = shops.where((s) => s.id != activeShopId).toList();
    final products = ref.watch(allManagedProductsProvider).value ?? [];
    final transfers = ref.watch(stockTransfersProvider).value ?? [];

    if (otherShops.isNotEmpty && (_fromShopId == null || _fromShopId == activeShopId)) {
      _fromShopId = otherShops.first.id;
    }
    if (_selectedProductId == null && products.isNotEmpty) {
      _selectedProductId = products.first.id;
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Request Stock Transfer',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              toShop != null
                  ? 'Requesting stock for: ${toShop.name}'
                  : 'Submit a stock request to the Store Owner for approval.',
              style: GoogleFonts.inter(fontSize: 12.5, color: context.inkSecondaryColor),
            ),
            const SizedBox(height: 16),

            if (otherShops.isEmpty || toShop == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Only one shop is currently configured. Ask the Store Owner to add another shop in Settings to enable inter-shop requests.',
                  style: GoogleFonts.inter(fontSize: 13, color: context.inkSecondaryColor),
                ),
              )
            else ...[
              Text(
                'Request From Shop',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.inkSecondaryColor,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _fromShopId,
                dropdownColor: context.cardBg,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: otherShops
                    .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (v) => setState(() => _fromShopId = v),
              ),
              const SizedBox(height: 12),

              Text(
                'Product',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.inkSecondaryColor,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: products.any((p) => p.id == _selectedProductId) ? _selectedProductId : null,
                dropdownColor: context.cardBg,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: products
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedProductId = v),
              ),
              const SizedBox(height: 12),

              Text(
                'Quantity Needed',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.inkSecondaryColor,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _qtyController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _notesController,
                decoration: InputDecoration(
                  hintText: 'Reason / note (optional)',
                  filled: true,
                  fillColor: context.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting || _selectedProductId == null
                      ? null
                      : () async {
                          final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
                          if (qty <= 0) return;
                          final fromShop = otherShops.firstWhere((s) => s.id == _fromShopId);
                          final product = products.firstWhere((p) => p.id == _selectedProductId);
                          setState(() => _isSubmitting = true);
                          try {
                            await ref.read(multiShopControllerProvider).requestTransfer(
                                  fromShop: fromShop,
                                  toShop: toShop,
                                  productId: product.id,
                                  productName: product.name,
                                  quantity: qty,
                                  notes: _notesController.text.trim(),
                                );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Requested $qty × ${product.name} from ${fromShop.name}'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                        },
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Send Request to Manager',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],

            if (transfers.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Recent Transfer Requests',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
              const SizedBox(height: 8),
              ...transfers.take(3).map((t) {
                final color = switch (t.status) {
                  TransferStatus.pending => AppColors.warning,
                  TransferStatus.completed || TransferStatus.approved => AppColors.success,
                  TransferStatus.rejected => AppColors.error,
                };
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${t.quantity} × ${t.productName}',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  subtitle: Text(
                    '${t.fromShopName} → ${t.toShopName}',
                    style: GoogleFonts.inter(fontSize: 11.5),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      t.status.label,
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
