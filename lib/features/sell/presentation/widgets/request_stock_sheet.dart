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
  final List<({String productId, String productName, int quantity})> _requestCart = [];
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
              'Stock Requests & Incoming Dispatches',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              toShop != null
                  ? 'Shop: ${toShop.name}'
                  : 'Submit a stock request or confirm incoming dispatches.',
              style: GoogleFonts.inter(fontSize: 12.5, color: context.inkSecondaryColor),
            ),
            const SizedBox(height: 16),

            // Incoming dispatches awaiting receipt at this shop
            if (toShop != null) ...[
              Builder(
                builder: (context) {
                  final incoming = transfers
                      .where((t) =>
                          t.toShopId == toShop.id && t.status == TransferStatus.dispatched)
                      .toList();
                  if (incoming.isEmpty) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 18),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Incoming Dispatches (${incoming.length})',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...incoming.map((t) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${t.quantity} × ${t.productName}',
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: context.inkColor,
                                          ),
                                        ),
                                        Text(
                                          'From ${t.fromShopName} • Dispatched by ${t.dispatchedByName ?? "Manager"}',
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            color: context.inkSecondaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () async {
                                      await ref
                                          .read(multiShopControllerProvider)
                                          .confirmReceipt(t);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Received ${t.quantity} × ${t.productName} into ${toShop.name}',
                                            ),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      minimumSize: Size.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text('Confirm Receipt', style: TextStyle(fontSize: 12)),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  );
                },
              ),
            ],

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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: context.elevatedBg,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _selectedProductId == null
                          ? null
                          : () {
                              final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
                              if (qty <= 0) return;
                              final product = products.firstWhere((p) => p.id == _selectedProductId);
                              setState(() {
                                final idx = _requestCart.indexWhere((e) => e.productId == product.id);
                                if (idx >= 0) {
                                  _requestCart[idx] = (
                                    productId: product.id,
                                    productName: product.name,
                                    quantity: _requestCart[idx].quantity + qty,
                                  );
                                } else {
                                  _requestCart.add((
                                    productId: product.id,
                                    productName: product.name,
                                    quantity: qty,
                                  ));
                                }
                                _qtyController.text = '5';
                              });
                            },
                      icon: Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              if (_requestCart.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Items to Request (${_requestCart.length})',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.inkSecondaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    color: context.elevatedBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    children: _requestCart.map((item) {
                      return ListTile(
                        dense: true,
                        title: Text(
                          item.productName,
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '× ${item.quantity}',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                              onPressed: () => setState(() {
                                _requestCart.removeWhere((e) => e.productId == item.productId);
                              }),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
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
                  onPressed: _isSubmitting || (_requestCart.isEmpty && _selectedProductId == null)
                      ? null
                      : () async {
                          final fromShop = otherShops.firstWhere((s) => s.id == _fromShopId);
                          final itemsToSend = _requestCart.isNotEmpty
                              ? List<({String productId, String productName, int quantity})>.from(_requestCart)
                              : [
                                  (
                                    productId: _selectedProductId!,
                                    productName: products.firstWhere((p) => p.id == _selectedProductId).name,
                                    quantity: int.tryParse(_qtyController.text.trim()) ?? 0,
                                  ),
                                ];
                          if (itemsToSend.any((i) => i.quantity <= 0)) return;

                          setState(() => _isSubmitting = true);
                          try {
                            await ref.read(multiShopControllerProvider).requestMultipleTransfers(
                                  fromShop: fromShop,
                                  toShop: toShop,
                                  items: itemsToSend,
                                  notes: _notesController.text.trim(),
                                );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    itemsToSend.length == 1
                                        ? 'Requested ${itemsToSend.first.quantity} × ${itemsToSend.first.productName} from ${fromShop.name}'
                                        : 'Requested ${itemsToSend.length} items from ${fromShop.name}',
                                  ),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                        },
                  icon: Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSubmitting
                        ? 'Submitting...'
                        : (_requestCart.isNotEmpty
                            ? 'Send ${_requestCart.length} Request(s) to Manager'
                            : 'Send Request to Manager'),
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
                  TransferStatus.dispatched => const Color(0xFF2563EB),
                  TransferStatus.received ||
                  TransferStatus.completed ||
                  TransferStatus.approved =>
                    AppColors.success,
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
