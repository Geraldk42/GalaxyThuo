import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_brand.dart';
import '../../../core/models/shop_models.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/services/audit_printer_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../products/data/providers/product_management_provider.dart';

class ShopsTransfersScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const ShopsTransfersScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<ShopsTransfersScreen> createState() => _ShopsTransfersScreenState();
}

class _ShopsTransfersScreenState extends ConsumerState<ShopsTransfersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Direct transfer state
  String? _fromShopId;
  String? _toShopId;
  String? _selectedProductId;
  final _qtyController = TextEditingController(text: '1');
  final _noteController = TextEditingController();
  final List<({String productId, String productName, int quantity})> _transferCart = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(pendingTransfersCountProvider);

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
          'Shops & Stock Transfers',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.inkColor,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Print / Export Audit Trail',
            icon: Icon(Icons.print_outlined, color: context.inkColor),
            onSelected: (action) async {
              final transfers = ref.read(stockTransfersProvider).value ?? [];
              if (transfers.isEmpty) {
                _showSnack('No transfer records to print', isError: true);
                return;
              }
              final businessName =
                  ref.read(storeProfileProvider).value?.businessName ?? AppBrand.defaultShopName;
              final actor = ref.read(currentStaffProvider).name;
              if (action == 'a4') {
                final bytes = await AuditPrinterService.generateTransferAuditReportPdf(
                  transfers: transfers,
                  businessName: businessName,
                  generatedBy: actor,
                  isThermal: false,
                );
                if (context.mounted) {
                  await AuditPrinterService.printPdf(context, bytes, 'Stock_Transfers_Audit.pdf');
                }
              } else if (action == 'thermal') {
                final bytes = await AuditPrinterService.generateTransferAuditReportPdf(
                  transfers: transfers,
                  businessName: businessName,
                  generatedBy: actor,
                  isThermal: true,
                );
                if (context.mounted) {
                  await AuditPrinterService.printPdf(context, bytes, 'Stock_Transfers_Thermal.pdf');
                }
              } else if (action == 'share') {
                final bytes = await AuditPrinterService.generateTransferAuditReportPdf(
                  transfers: transfers,
                  businessName: businessName,
                  generatedBy: actor,
                  isThermal: false,
                );
                if (context.mounted) {
                  await AuditPrinterService.sharePdf(context, bytes, 'Stock_Transfers_Audit.pdf');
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
          tabs: [
            const Tab(text: 'Transfer'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Requests'),
                  if (pendingCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$pendingCount',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Shops'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDirectTransferTab(),
          _buildRequestsAndHistoryTab(),
          _buildShopsInventoryTab(),
        ],
      ),
    );
  }

  // ── TAB 1: Direct Owner Stock Transfer ─────────────────────────────────────
  Widget _buildDirectTransferTab() {
    final shops = ref.watch(shopsProvider).value ?? [];
    final products = ref.watch(allManagedProductsProvider).value ?? [];
    final allInv = ref.watch(allShopInventoryProvider).value ?? [];

    if (shops.length < 2) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront_outlined, size: 52, color: AppColors.primary),
              const SizedBox(height: 14),
              Text(
                'Add a Second Shop First',
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Create at least two shops in the "Shops" tab to transfer stock between locations.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: context.inkSecondaryColor),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () {
                  _tabController.animateTo(2);
                  _showCreateShopDialog();
                },
                icon: Icon(Icons.add_business_rounded, size: 18),
                label: Text('Create New Shop'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    _fromShopId ??= shops.first.id;
    _toShopId ??= shops.where((s) => s.id != _fromShopId).first.id;
    if (_selectedProductId == null && products.isNotEmpty) {
      _selectedProductId = products.first.id;
    }

    int stockIn(String shopId, String? productId) {
      if (productId == null) return 0;
      final match = allInv.where((i) => i.shopId == shopId && i.productId == productId).firstOrNull;
      if (match != null) return match.stockQuantity;
      if (shopId == shops.firstWhere((s) => s.isMain, orElse: () => shops.first).id) {
        return products.where((p) => p.id == productId).firstOrNull?.stockQuantity ?? 0;
      }
      return 0;
    }

    final fromStock = stockIn(_fromShopId!, _selectedProductId);
    final toStock = stockIn(_toShopId!, _selectedProductId);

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
              Text(
                'Transfer Stock Between Shops',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.inkColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Move inventory immediately with a full audit trail.',
                style: GoogleFonts.inter(fontSize: 12.5, color: context.inkSecondaryColor),
              ),
              const SizedBox(height: 16),

              _label('From Shop (Source)'),
              DropdownButtonFormField<String>(
                initialValue: _fromShopId,
                decoration: _dropdownDecoration(),
                dropdownColor: context.cardBg,
                items: shops
                    .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _fromShopId = val;
                    if (_toShopId == val) {
                      _toShopId = shops.firstWhere((s) => s.id != val).id;
                    }
                  });
                },
              ),
              const SizedBox(height: 14),

              _label('To Shop (Destination)'),
              DropdownButtonFormField<String>(
                initialValue: _toShopId,
                decoration: _dropdownDecoration(),
                dropdownColor: context.cardBg,
                items: shops
                    .where((s) => s.id != _fromShopId)
                    .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _toShopId = val);
                },
              ),
              const SizedBox(height: 14),

              _label('Product'),
              DropdownButtonFormField<String>(
                initialValue: products.any((p) => p.id == _selectedProductId) ? _selectedProductId : null,
                decoration: _dropdownDecoration(),
                dropdownColor: context.cardBg,
                isExpanded: true,
                items: products
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.name} (Source: ${stockIn(_fromShopId!, p.id)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (val) => setState(() => _selectedProductId = val),
              ),
              const SizedBox(height: 10),

              if (_selectedProductId != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: context.elevatedBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Source stock: $fromStock',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: fromStock > 0 ? AppColors.success : AppColors.error,
                        ),
                      ),
                      Text(
                        'Destination stock: $toStock',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.inkSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),

              _label('Quantity to Transfer'),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.inter(color: context.inkColor, fontWeight: FontWeight.w600),
                      decoration: _dropdownDecoration(hint: 'Enter quantity'),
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
                              if (qty <= 0) {
                                _showSnack('Enter a valid quantity greater than 0', isError: true);
                                return;
                              }
                              final product = products.firstWhere((p) => p.id == _selectedProductId);
                              final existingQty = _transferCart
                                  .where((e) => e.productId == product.id)
                                  .fold<int>(0, (s, e) => s + e.quantity);
                              if (existingQty + qty > fromStock) {
                                _showSnack(
                                  'Only $fromStock available in source shop for ${product.name}',
                                  isError: true,
                                );
                                return;
                              }
                              setState(() {
                                final idx = _transferCart.indexWhere((e) => e.productId == product.id);
                                if (idx >= 0) {
                                  _transferCart[idx] = (
                                    productId: product.id,
                                    productName: product.name,
                                    quantity: _transferCart[idx].quantity + qty,
                                  );
                                } else {
                                  _transferCart.add((
                                    productId: product.id,
                                    productName: product.name,
                                    quantity: qty,
                                  ));
                                }
                                _qtyController.text = '1';
                              });
                            },
                      icon: Icon(Icons.add_rounded, size: 18),
                      label: Text('Add'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              if (_transferCart.isNotEmpty) ...[
                const SizedBox(height: 14),
                _label('Items to Transfer (${_transferCart.length})'),
                Container(
                  decoration: BoxDecoration(
                    color: context.elevatedBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    children: _transferCart.map((item) {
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
                                _transferCart.removeWhere((e) => e.productId == item.productId);
                              }),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              _label('Note / Reference (Optional)'),
              TextField(
                controller: _noteController,
                style: GoogleFonts.inter(color: context.inkColor),
                decoration: _dropdownDecoration(hint: 'e.g. Weekend restock'),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting || (_transferCart.isEmpty && _selectedProductId == null)
                      ? null
                      : () async {
                          final fromShop = shops.firstWhere((s) => s.id == _fromShopId);
                          final toShop = shops.firstWhere((s) => s.id == _toShopId);
                          final itemsToSend = _transferCart.isNotEmpty
                              ? List<({String productId, String productName, int quantity})>.from(_transferCart)
                              : [
                                  (
                                    productId: _selectedProductId!,
                                    productName: products.firstWhere((p) => p.id == _selectedProductId).name,
                                    quantity: int.tryParse(_qtyController.text.trim()) ?? 0,
                                  ),
                                ];

                          if (itemsToSend.any((i) => i.quantity <= 0)) {
                            _showSnack('Enter a valid quantity greater than 0', isError: true);
                            return;
                          }

                          setState(() => _isSubmitting = true);
                          try {
                            await ref.read(multiShopControllerProvider).directTransferMultiple(
                                  fromShop: fromShop,
                                  toShop: toShop,
                                  items: itemsToSend,
                                  notes: _noteController.text.trim(),
                                );
                            setState(() => _transferCart.clear());
                            _qtyController.text = '1';
                            _noteController.clear();
                            _showSnack(
                              itemsToSend.length == 1
                                  ? 'Transferred ${itemsToSend.first.quantity} × ${itemsToSend.first.productName} to ${toShop.name}'
                                  : 'Transferred ${itemsToSend.length} items to ${toShop.name}',
                            );
                          } catch (e) {
                            _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                          } finally {
                            if (mounted) setState(() => _isSubmitting = false);
                          }
                        },
                  icon: Icon(Icons.swap_horiz_rounded, size: 20),
                  label: Text(
                    _isSubmitting
                        ? 'Transferring...'
                        : (_transferCart.isNotEmpty
                            ? 'Transfer ${_transferCart.length} Item(s) Now'
                            : 'Transfer Stock Now'),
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

  // ── TAB 2: Cashier Requests & Paper Trail ──────────────────────────────────
  Widget _buildRequestsAndHistoryTab() {
    final transfersAsync = ref.watch(stockTransfersProvider);

    return transfersAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => Center(child: Text('Error loading transfers: $e')),
      data: (transfers) {
        if (transfers.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.receipt_long_outlined, size: 48, color: context.inkMutedColor),
                const SizedBox(height: 12),
                Text(
                  'No stock transfers yet',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.inkSecondaryColor,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: transfers.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final t = transfers[index];
            final isPending = t.status == TransferStatus.pending;
            final isDispatched = t.status == TransferStatus.dispatched;
            final statusColor = switch (t.status) {
              TransferStatus.pending => AppColors.warning,
              TransferStatus.dispatched => const Color(0xFF2563EB),
              TransferStatus.received ||
              TransferStatus.completed ||
              TransferStatus.approved =>
                AppColors.success,
              TransferStatus.rejected => AppColors.error,
            };

            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isPending
                      ? AppColors.warning.withValues(alpha: 0.5)
                      : (isDispatched
                          ? const Color(0xFF2563EB).withValues(alpha: 0.5)
                          : context.borderColor),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${t.transferNumber} • ${DateFormat('dd MMM, hh:mm a').format(t.createdAt)}',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.inkMutedColor,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              t.status.label,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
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
                                final bytes = await AuditPrinterService.generateTransferVoucherPdf(
                                  transfer: t,
                                  businessName: businessName,
                                  isThermal: false,
                                );
                                if (context.mounted) {
                                  await AuditPrinterService.sharePdf(
                                      context, bytes, '${t.transferNumber}.pdf');
                                }
                              } else {
                                final bytes = await AuditPrinterService.generateTransferVoucherPdf(
                                  transfer: t,
                                  businessName: businessName,
                                  isThermal: mode == 'thermal',
                                );
                                if (context.mounted) {
                                  await AuditPrinterService.printPdf(
                                      context, bytes, '${t.transferNumber}.pdf');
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
                  const SizedBox(height: 8),
                  Text(
                    '${t.quantity} × ${t.productName}',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.inkColor,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '${t.fromShopName}  →  ${t.toShopName}',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Requested by: ${t.requestedByName}'
                    '${t.dispatchedByName != null ? '\nDispatched by: ${t.dispatchedByName}${t.dispatchedAt != null ? ' (${DateFormat('dd MMM, hh:mm a').format(t.dispatchedAt!)})' : ''}' : ''}'
                    '${t.receivedByName != null ? '\nReceived by: ${t.receivedByName}${t.receivedAt != null ? ' (${DateFormat('dd MMM, hh:mm a').format(t.receivedAt!)})' : ''}' : ''}',
                    style: GoogleFonts.inter(fontSize: 12, height: 1.4, color: context.inkSecondaryColor),
                  ),
                  if (t.notes != null && t.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Note: ${t.notes}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: context.inkMutedColor,
                      ),
                    ),
                  ],
                  if (isPending) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await ref.read(multiShopControllerProvider).rejectTransfer(t);
                              _showSnack('Request ${t.transferNumber} rejected');
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _showApproveTransferDialog(t),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Dispatch'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (isDispatched) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            await ref.read(multiShopControllerProvider).confirmReceipt(t);
                            _showSnack('Confirmed receipt of ${t.quantity} × ${t.productName} at ${t.toShopName}');
                          } catch (e) {
                            _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
                          }
                        },
                        icon: const Icon(Icons.inventory_rounded, size: 17),
                        label: const Text('Confirm Receipt at Destination'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── TAB 3: Shops & Multi-Shop Inventory Overview ───────────────────────────
  Widget _buildShopsInventoryTab() {
    final shops = ref.watch(shopsProvider).value ?? [];
    final activeShopId = ref.watch(activeShopIdProvider);
    final allInv = ref.watch(allShopInventoryProvider).value ?? [];
    final products = ref.watch(allManagedProductsProvider).value ?? [];
    final staffList = ref.watch(staffDirectoryProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your Shops (${shops.length})',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
            ElevatedButton.icon(
              onPressed: _showCreateShopDialog,
              icon: Icon(Icons.add_business_rounded, size: 16),
              label: Text('Add Shop'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ...shops.map((shop) {
          final isCurrent = shop.id == activeShopId;
          final shopInv = allInv.where((i) => i.shopId == shop.id).toList();
          final totalUnits = shopInv.fold<int>(0, (sum, i) => sum + i.stockQuantity);
          final assignedCashiers = staffList
              .where((s) => s.isCashier && (s.shopId == shop.id || (s.shopId == null && shop.isMain)))
              .toList();

          return Container(
            margin: EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCurrent ? AppColors.primary : context.borderColor,
                width: isCurrent ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      shop.isMain ? Icons.store_rounded : Icons.storefront_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                shop.name,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: context.inkColor,
                                ),
                              ),
                              if (shop.isMain) ...[
                                SizedBox(width: 6),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Main',
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (shop.location != null && shop.location!.isNotEmpty)
                            Text(
                              shop.location!,
                              style: GoogleFonts.inter(fontSize: 12, color: context.inkSecondaryColor),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: context.inkSecondaryColor),
                      tooltip: 'Rename Shop',
                      onPressed: () => _showRenameShopDialog(shop),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Total Stock: $totalUnits units • Cashiers: ${assignedCashiers.isEmpty ? "None" : assignedCashiers.map((c) => c.name).join(", ")}',
                  style: GoogleFonts.inter(fontSize: 12.5, color: context.inkSecondaryColor),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showShopInventoryModal(shop, products, shopInv),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('View Inventory'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: shop.isWarehouse || isCurrent
                            ? null
                            : () {
                                ref.read(ownerSelectedShopIdProvider.notifier).state = shop.id;
                                _showSnack('Switched active shop to ${shop.name}');
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (shop.isWarehouse || isCurrent) ? Colors.grey : AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          shop.isWarehouse
                              ? 'Warehouse Only'
                              : (isCurrent ? 'Active Shop' : 'Switch Here'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showApproveTransferDialog(StockTransfer t) {
    final qtyCtrl = TextEditingController(text: t.quantity.toString());
    final noteCtrl = TextEditingController();
    final allInv = ref.read(allShopInventoryProvider).value ?? [];
    final sourceStock = allInv
            .where((i) => i.shopId == t.fromShopId && i.productId == t.productId)
            .firstOrNull
            ?.stockQuantity ??
        0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Fulfill Transfer Request',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${t.productName}\n${t.fromShopName} → ${t.toShopName}',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
            const SizedBox(height: 6),
            Text(
              'Requested: ${t.quantity} • Available in ${t.fromShopName}: $sourceStock',
              style: GoogleFonts.inter(fontSize: 12, color: ctx.inkSecondaryColor),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: _dropdownDecoration(hint: 'Quantity to fulfill'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: _dropdownDecoration(hint: 'Approval / partial note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
              if (qty <= 0) {
                _showSnack('Enter a valid quantity greater than 0', isError: true);
                return;
              }
              Navigator.of(ctx).pop();
              try {
                await ref.read(multiShopControllerProvider).approveTransfer(
                      t,
                      approvedQuantity: qty,
                      approvalNote: noteCtrl.text.trim(),
                    );
                _showSnack(
                  qty == t.quantity
                      ? 'Approved & transferred $qty × ${t.productName}'
                      : 'Partially fulfilled $qty of ${t.quantity} × ${t.productName}',
                );
              } catch (e) {
                _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
            child: const Text('Confirm Transfer'),
          ),
        ],
      ),
    );
  }

  void _showCreateShopDialog() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    ShopType selectedType = ShopType.shop;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: ctx.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Create New Location', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: _dropdownDecoration(hint: 'Name (e.g. Westlands Branch)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: locCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: _dropdownDecoration(hint: 'Location (optional)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ShopType>(
                initialValue: selectedType,
                dropdownColor: ctx.cardBg,
                decoration: _dropdownDecoration(),
                items: ShopType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedType = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref.read(multiShopControllerProvider).createShop(
                      name: nameCtrl.text.trim(),
                      location: locCtrl.text.trim(),
                      shopType: selectedType,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameShopDialog(Shop shop) {
    final nameCtrl = TextEditingController(text: shop.name);
    final locCtrl = TextEditingController(text: shop.location ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit Shop', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dropdownDecoration(hint: 'Shop name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: locCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _dropdownDecoration(hint: 'Location (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await ref.read(multiShopControllerProvider).renameShop(
                    id: shop.id,
                    name: nameCtrl.text.trim(),
                    location: locCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showShopInventoryModal(Shop shop, List<dynamic> products, List<ShopInventoryItem> shopInv) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Text(
              '${shop.name} — Inventory',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: ctx.inkColor),
            ),
            const Divider(height: 20),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: products.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, idx) {
                  final p = products[idx];
                  final qty = shopInv
                          .where((i) => i.productId == p.id)
                          .firstOrNull
                          ?.stockQuantity ??
                      0;
                  return ListTile(
                    dense: true,
                    title: Text(p.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                    trailing: Text(
                      '$qty in stock',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: qty <= 0
                            ? AppColors.error
                            : (qty <= p.lowStockThreshold ? AppColors.warning : AppColors.success),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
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

  InputDecoration _dropdownDecoration({String? hint}) => InputDecoration(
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

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.primary,
      ),
    );
  }
}
