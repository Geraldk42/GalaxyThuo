import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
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
    final hasSearchQuery = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleSpacing: 16,
        title: Text(
          'Mautamu',
          style: GoogleFonts.inter(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.6,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: Center(child: OperatorBadge()),
          ),
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: SyncIndicator()),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Search & Barcode Scan Bar ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderHairline),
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
                  const Padding(
                    padding: EdgeInsets.only(left: 12, right: 8),
                    child: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.inkTertiary,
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
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search sweets or scan...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.inkTertiary,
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
                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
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
            child: Text(
              hasSearchQuery ? 'Search Results' : 'Products',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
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
                    const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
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
                                border: Border.all(color: const Color(0xFFFBCFE8)),
                              ),
                              child: const Icon(Icons.search_off_rounded, size: 24, color: AppColors.primary),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              hasSearchQuery
                                  ? 'No sweets matching "${_searchController.text.trim()}"'
                                  : 'No sweets found in this category',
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
