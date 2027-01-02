import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/security/widgets/operator_badge.dart';
import '../../../core/services/release_notes_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sync_indicator.dart';
import '../../../shared/widgets/barcode_scanner_modal.dart';
import '../../onboarding/presentation/tutorial_sheet.dart';
import '../data/providers/cart_provider.dart';
import '../data/providers/database_provider.dart';
import '../data/providers/products_provider.dart';
import 'widgets/category_filter_row.dart';
import 'widgets/floating_cart_bar.dart';
import 'widgets/product_card.dart';
import 'widgets/product_list_table.dart';
import 'widgets/request_stock_sheet.dart';

class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key});

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstRunAndReleaseNotes();
    });
  }

  Future<void> _checkFirstRunAndReleaseNotes() async {
    final shouldTutorial = await TutorialSheet.shouldShowTutorial();
    final shouldWhatsNew = await ReleaseNotesService.shouldShowWhatsNew();

    if (!mounted) return;

    if (shouldWhatsNew) {
      // User upgraded to a new version: show release notes only (no tutorial on update)
      ReleaseNotesService.showWhatsNewDialog(context);
    } else if (shouldTutorial) {
      // First-time fresh install: show the main app tutorial
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const TutorialSheet(),
      );
      // Record current version as seen so What's New doesn't immediately repeat
      await ReleaseNotesService.markCurrentVersionSeen();
    } else {
      // Check if current logged-in operator is a cashier who hasn't seen the cashier tutorial
      final currentStaff = ref.read(currentStaffProvider);
      if (currentStaff.isCashier) {
        final shouldCashierTutorial =
            await TutorialSheet.shouldShowCashierTutorial(currentStaff.id);
        if (shouldCashierTutorial && mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => TutorialSheet(
              customSteps: TutorialSheet.cashierSteps,
              customStorageKey: TutorialSheet.cashierStorageKey(currentStaff.id),
            ),
          );
        }
      }
    }
  }

  void _openBarcodeScanner() {
    showDialog(
      context: context,
      builder: (_) => BarcodeScannerModal(
        onBarcodeDetected: (barcode) async {
          final db = ref.read(databaseProvider);
          final product = await db.productDao.findByBarcode(barcode);
          if (product != null) {
            final added = ref.read(cartProvider.notifier).addItem(product);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(added
                      ? 'Added ${product.name} to cart'
                      : (product.stockQuantity <= 0
                          ? '${product.name} is out of stock'
                          : 'Cannot add more: only ${product.stockQuantity} in stock')),
                  backgroundColor: added ? AppColors.primary : AppColors.warning,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('No product found for barcode "$barcode"'),
                  backgroundColor: Colors.grey.shade800,
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          }
        },
      ),
    );
  }

  Future<void> _handleBarcodeSubmission(String val) async {
    final query = val.trim();
    if (query.isEmpty) return;
    final db = ref.read(databaseProvider);
    final product = await db.productDao.findByBarcode(query);
    if (product != null) {
      final added = ref.read(cartProvider.notifier).addItem(product);
      _searchController.clear();
      ref.read(productSearchQueryProvider.notifier).state = '';
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(added
                ? 'Added ${product.name} to cart'
                : (product.stockQuantity <= 0
                    ? '${product.name} is out of stock'
                    : 'Cannot add more: only ${product.stockQuantity} in stock')),
            backgroundColor: added ? AppColors.primary : AppColors.warning,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final cart = ref.watch(cartProvider);
    final activeTab = ref.watch(activeTabProvider);
    final viewMode = ref.watch(sellViewModeProvider);
    final hasSearchQuery = _searchController.text.trim().isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
    final surfaceBg = isDark ? AppColors.darkSurface : Colors.white;
    final borderCol = isDark ? AppColors.darkBorderHairline : AppColors.borderHairline;
    final inkCol = isDark ? AppColors.darkInk : AppColors.ink;
    final mutedCol = isDark ? AppColors.darkInkMuted : AppColors.inkTertiary;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        elevation: 0,
        titleSpacing: 16,
        title: Builder(
          builder: (context) {
            final activeShop = ref.watch(activeShopProvider);
            final profile = ref.watch(storeProfileProvider).value;
            final shopsCount = ref.watch(shopsProvider).value?.length ?? 1;
            final inTransit = ref.watch(inTransitCountProvider);
            final titleText = (profile != null && profile.businessName.isNotEmpty)
                ? profile.businessName
                : 'DukaFlow';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    letterSpacing: -0.5,
                  ),
                ),
                if (activeShop != null && (shopsCount > 1 || activeShop.isWarehouse))
                  Text(
                    activeShop.isWarehouse
                        ? '${activeShop.name} (Warehouse)'
                        : activeShop.name,
                    style: GoogleFonts.inter(
                      color: context.inkSecondaryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  )
                else if (inTransit > 0)
                  Text(
                    '$inTransit incoming dispatch(es)',
                    style: GoogleFonts.inter(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Request Stock Transfer',
            icon: Icon(Icons.move_to_inbox_outlined, color: inkCol, size: 21),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const RequestStockSheet(),
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Center(child: OperatorBadge()),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: SyncIndicator()),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activeTab != null)
            Container(
              width: double.infinity,
              margin: EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.accentTintBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Adding to Tab: ${activeTab.customerName ?? activeTab.orderNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ref.read(activeTabProvider.notifier).state = null,
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // ── Search & Barcode Scan Bar ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: surfaceBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderCol),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    child: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: mutedCol,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textAlignVertical: TextAlignVertical.center,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: inkCol,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search menu or scan...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: mutedCol,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (val) {
                        ref.read(productSearchQueryProvider.notifier).state = val;
                        setState(() {});
                      },
                      onSubmitted: _handleBarcodeSubmission,
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        ref.read(productSearchQueryProvider.notifier).state = '';
                        setState(() {});
                      },
                    ),
                  Container(
                    height: 20,
                    width: 1,
                    color: AppColors.borderHairline,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  IconButton(
                    constraints: BoxConstraints(minWidth: 38, minHeight: 38),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    tooltip: 'Scan Barcode',
                    onPressed: _openBarcodeScanner,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
          const CategoryFilterRow(),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  hasSearchQuery ? 'Search Results' : 'Products',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: inkCol,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: surfaceBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderCol),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ViewModeButton(
                        icon: Icons.grid_view_rounded,
                        tooltip: 'Grid View',
                        selected: viewMode == SellViewMode.grid,
                        onTap: () => ref.read(sellViewModeProvider.notifier).setMode(SellViewMode.grid),
                      ),
                      _ViewModeButton(
                        icon: Icons.table_rows_rounded,
                        tooltip: 'List View',
                        selected: viewMode == SellViewMode.list,
                        onTap: () => ref.read(sellViewModeProvider.notifier).setMode(SellViewMode.list),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: productsAsync.when(
              loading: () => _ShimmerGrid(),
              error: (e, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
                    const SizedBox(height: 8),
                    Text('Could not load products', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
                  ],
                ),
              ),
              data: (products) {
                if (products.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                        decoration: BoxDecoration(
                          color: AppColors.blushCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFBCFE8)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Color(0xFFFBCFE8)),
                              ),
                              child: Icon(Icons.search_off_rounded, size: 24, color: AppColors.primary),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              hasSearchQuery
                                  ? 'No items matching "${_searchController.text.trim()}"'
                                  : 'No items found in this category',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Try selecting another category or clear your search query.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                if (viewMode == SellViewMode.list) {
                  return ProductListTable(products: products);
                }

                final screenWidth = MediaQuery.of(context).size.width;
                final int crossAxisCount = screenWidth > 900 ? 4 : (screenWidth > 600 ? 3 : 2);
                final double childAspectRatio = screenWidth > 600 ? 0.85 : 0.78;

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: childAspectRatio,
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) => ProductCard(product: products[i]),
                );
              },
            ),
          ),
        ],
      ),
      bottomSheet: cart.isEmpty ? null : const FloatingCartBar(),
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModeButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 17,
            color: selected
                ? Colors.white
                : (isDark ? AppColors.darkInkSecondary : AppColors.inkSecondary),
          ),
        ),
      ),
    );
  }
}

class _ShimmerGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final int crossAxisCount = screenWidth > 900 ? 4 : (screenWidth > 600 ? 3 : 2);
    final double childAspectRatio = screenWidth > 600 ? 0.85 : 0.78;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: crossAxisCount * 3,
      itemBuilder: (context, idx) => Shimmer.fromColors(
        baseColor: const Color(0xFFE8D0DC),
        highlightColor: const Color(0xFFFFF5F8),
        child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
      ),
    );
  }
}
