import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../sell/data/providers/products_provider.dart';
import '../data/providers/product_management_provider.dart';
import 'add_edit_product_screen.dart';

class ProductsManagementScreen extends ConsumerStatefulWidget {
  const ProductsManagementScreen({super.key});

  @override
  ConsumerState<ProductsManagementScreen> createState() => _ProductsManagementScreenState();
}

class _ProductsManagementScreenState extends ConsumerState<ProductsManagementScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(manageSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredManagedProductsProvider);
    final activeCategory = ref.watch(manageCategoryFilterProvider);
    final lowStockOnly = ref.watch(manageLowStockOnlyProvider);
    final lowStockCount = ref.watch(lowStockCountProvider);
    final controller = ref.read(productManagementControllerProvider);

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
          'Product Catalog',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.3,
            color: context.inkColor,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditProductScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: Text(
          'Add Product',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      body: Column(
        children: [
          // Search & Filters Header
          Container(
            color: context.scaffoldBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                // Row 1: Search Bar (Full Width across the screen)
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderColor),
                    boxShadow: const [
                      BoxShadow(color: AppColors.cardShadow, blurRadius: 4, offset: Offset(0, 1)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 12, right: 8),
                        child: Icon(Icons.search_rounded, size: 20, color: context.inkMutedColor),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          textAlignVertical: TextAlignVertical.center,
                          onChanged: (val) {
                            ref.read(manageSearchQueryProvider.notifier).state = val;
                            setState(() {});
                          },
                          style: GoogleFonts.inter(fontSize: 14, color: context.inkColor, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: 'Search products by name...',
                            hintStyle: GoogleFonts.inter(fontSize: 13.5, color: context.inkMutedColor, fontWeight: FontWeight.w400),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.inkSecondary,
                          ),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            ref.read(manageSearchQueryProvider.notifier).state = '';
                            setState(() {});
                          },
                        ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Row 2: Category Filter Pills (Dynamic Single-Row Layout)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth;
                    final categories = ProductCategory.values;

                    return SizedBox(
                      height: 36,
                      child: Row(
                        children: categories.map((cat) {
                          final isSelected = activeCategory == cat;
                          final isLast = cat == categories.last;
                          final label = (cat == ProductCategory.softDrink && availableWidth < 430)
                              ? 'Drinks'
                              : cat.label;

                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: isLast ? 0 : 5),
                              child: GestureDetector(
                                onTap: () {
                                  if (!isSelected) {
                                    ref.read(manageCategoryFilterProvider.notifier).state = cat;
                                  }
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeInOut,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected ? AppColors.primary : context.cardBg,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : context.borderColor,
                                      width: 1,
                                    ),
                                    boxShadow: isSelected
                                        ? const [
                                            BoxShadow(
                                              color: AppColors.pinkShadow,
                                              blurRadius: 6,
                                              offset: Offset(0, 2),
                                            ),
                                          ]
                                        : const [
                                            BoxShadow(
                                              color: AppColors.cardShadow,
                                              blurRadius: 3,
                                              offset: Offset(0, 1),
                                            ),
                                          ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                          color: isSelected ? Colors.white : AppColors.inkSecondary,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),

                // Row 3: Inventory Sub-Bar (Item Count & Low Stock Quick Filter)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Inventory Catalog',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        ref.read(manageLowStockOnlyProvider.notifier).state = !lowStockOnly;
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: lowStockOnly
                              ? AppColors.primary
                              : (lowStockCount > 0 ? const Color(0xFFFEF3C7) : Colors.white),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: lowStockOnly
                                ? AppColors.primary
                                : (lowStockCount > 0 ? const Color(0xFFFDE68A) : AppColors.borderHairline),
                            width: 1,
                          ),
                          boxShadow: const [
                            BoxShadow(color: AppColors.cardShadow, blurRadius: 3, offset: Offset(0, 1)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: lowStockOnly
                                  ? Colors.white
                                  : (lowStockCount > 0 ? const Color(0xFFD97706) : AppColors.inkSecondary),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              lowStockCount > 0 ? 'Low Stock ($lowStockCount)' : 'Low Stock Only',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: lowStockOnly ? FontWeight.w700 : FontWeight.w500,
                                color: lowStockOnly
                                    ? Colors.white
                                    : (lowStockCount > 0 ? const Color(0xFF92400E) : AppColors.inkSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Product List
          Expanded(
            child: productsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
              ),
              error: (e, _) => Center(child: Text('Error loading products: $e')),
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
                              child: const Icon(Icons.restaurant_menu_outlined, size: 24, color: AppColors.primary),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'No menu items in inventory yet',
                              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap + below to add your first food or drink item.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return _buildProductTile(context, item, controller);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Two-row spacious card architecture that completely eliminates cramped text clipping.
  Widget _buildProductTile(
    BuildContext context,
    Product item,
    ProductManagementController controller,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isActive ? context.borderColor : const Color(0xFFFCA5A5),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddEditProductScreen(product: item),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── ROW 1: Thumbnail + Full-Width Product Title & Price ────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Thumbnail (clean rounded box with illustrative emoji)
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.categoryBg(item.category, isDark: context.isDarkMode),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: context.subtleBorderColor),
                      ),
                      child: Center(
                        child: Text(
                          AppColors.categoryEmoji(item.category),
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Product Name & Category Subtitle (Full Horizontal Space)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              letterSpacing: -0.2,
                              color: item.isActive ? AppColors.ink : AppColors.inkMuted,
                              decoration: item.isActive ? null : TextDecoration.lineThrough,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.category.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.inkMuted,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Price with tabular numerals to avoid jitter
                    Text(
                      formatPrice(item.price),
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        fontFeatures: [const FontFeature.tabularFigures()],
                        color: item.isActive ? AppColors.ink : AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.borderHairlineSubtle),
                const SizedBox(height: 8),

                // ── ROW 2: Inventory Stock Badge, Active Pill & Action Controls ──
                Row(
                  children: [
                    // Stock Status Pill
                    _buildStockBadge(item),
                    const SizedBox(width: 8),

                    // Active / Archived Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.isActive
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: item.isActive
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                      child: Text(
                        item.isActive ? 'ACTIVE' : 'ARCHIVED',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: item.isActive ? const Color(0xFF059669) : AppColors.inkMuted,
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Quick Restock Button
                    IconButton(
                      icon: const Icon(Icons.add_box_outlined, color: AppColors.primary, size: 20),
                      tooltip: 'Quick Restock',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: () => _showRestockDialog(context, item, controller),
                    ),

                    // Active Switch
                    Transform.scale(
                      scale: 0.82,
                      child: Switch(
                        value: item.isActive,
                        activeThumbColor: AppColors.primary,
                        onChanged: (val) {
                          controller.toggleActive(item.id, item.isActive);
                        },
                      ),
                    ),

                    // More Actions (Edit / Delete)
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.inkSecondary),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onSelected: (action) {
                        if (action == 'restock') {
                          _showRestockDialog(context, item, controller);
                        } else if (action == 'edit') {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AddEditProductScreen(product: item),
                            ),
                          );
                        } else if (action == 'delete') {
                          _showDeleteConfirm(context, item, controller);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'restock',
                          child: Row(children: [
                            const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text('Restock Inventory', style: GoogleFonts.inter(fontSize: 13)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(children: [
                            const Icon(Icons.edit_outlined, size: 18, color: AppColors.ink),
                            const SizedBox(width: 8),
                            Text('Edit Details', style: GoogleFonts.inter(fontSize: 13)),
                          ]),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(children: [
                            const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                            const SizedBox(width: 8),
                            Text('Delete Permanently', style: GoogleFonts.inter(fontSize: 13, color: AppColors.error)),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStockBadge(Product item) {
    final isOutOfStock = item.stockQuantity <= 0;
    final isLowStock = item.stockQuantity <= item.lowStockThreshold;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final String label;

    if (isOutOfStock) {
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      textColor = const Color(0xFFDC2626);
      label = 'Out of Stock';
    } else if (isLowStock) {
      bgColor = const Color(0xFFFFFBEB);
      borderColor = const Color(0xFFFDE68A);
      textColor = const Color(0xFFD97706);
      label = '${item.stockQuantity} left';
    } else {
      bgColor = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFFBBF7D0);
      textColor = const Color(0xFF16A34A);
      label = '${item.stockQuantity} in stock';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  void _showRestockDialog(
    BuildContext context,
    Product item,
    ProductManagementController controller,
  ) {
    final textController = TextEditingController(text: '10');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Restock ${item.name}',
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current stock: ${item.stockQuantity} units',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: item.stockQuantity <= item.lowStockThreshold
                    ? AppColors.error
                    : AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Quick Add:',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [5, 10, 20, 50].map((qty) {
                return ActionChip(
                  label: Text('+$qty'),
                  labelStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                  backgroundColor: ctx.accentTintBg,
                  side: BorderSide(color: ctx.borderColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  onPressed: () {
                    textController.text = qty.toString();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              keyboardType: TextInputType.number,
              style: GoogleFonts.inter(color: ctx.inkColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Quantity to add',
                labelStyle: GoogleFonts.inter(color: ctx.inkSecondaryColor),
                filled: true,
                fillColor: ctx.elevatedBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: ctx.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: ctx.borderColor),
                ),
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
              final delta = int.tryParse(textController.text.trim()) ?? 0;
              Navigator.of(ctx).pop();
              if (delta > 0) {
                controller.adjustStock(item.id, delta);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added $delta units to ${item.name}'),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid quantity greater than 0'),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Restock'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirm(
    BuildContext context,
    Product item,
    ProductManagementController controller,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete ${item.name}?',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        content: Text(
          'This will permanently remove this product from local inventory and remote backup.',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              controller.deleteProduct(item.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.name} deleted from catalog'),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
