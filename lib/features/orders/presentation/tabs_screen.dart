import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/database/app_database.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/security/widgets/operator_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/sync_indicator.dart';
import '../data/providers/orders_provider.dart';
import 'widgets/order_card.dart';

/// Dedicated Tabs menu showing Open Tabs (active `pending` bills) and
/// Previous Tabs (settled/voided orders). Automatically scoped to the active
/// cashier, while Store Owners see all staff tabs.
class TabsScreen extends ConsumerStatefulWidget {
  const TabsScreen({super.key});

  @override
  ConsumerState<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends ConsumerState<TabsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(isOwnerProvider);
    final openTabsAsync = ref.watch(openTabsProvider);
    final previousOrdersAsync = ref.watch(allOrdersProvider);

    final openTabs = openTabsAsync.value ?? [];
    final openTabsTotal = openTabs.fold(0.0, (sum, o) => sum + o.total);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 6),
            child: Center(child: OperatorBadge()),
          ),
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: SyncIndicator()),
          ),
        ],
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isOwner ? 'All Tabs' : 'My Tabs',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: -0.3,
                color: context.inkColor,
              ),
            ),
            if (openTabs.isNotEmpty)
              Text(
                'Open: ${formatPrice(openTabsTotal)} (${openTabs.length} active)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: context.inkMutedColor,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: [
            Tab(text: 'Open Tabs (${openTabs.length})'),
            const Tab(text: 'Previous Tabs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabsList(
            context: context,
            asyncOrders: openTabsAsync,
            emptyTitle: 'No open tabs',
            emptySubtitle:
                'Tap "Open Tab (Save Bill)" at checkout with a customer or table name to hold a bill.',
            showViewPreviousButton: true,
            onRefresh: () async => ref.invalidate(openTabsProvider),
          ),
          _buildTabsList(
            context: context,
            asyncOrders: previousOrdersAsync.whenData(
              (orders) => orders
                  .where((o) => o.customerName != null && o.customerName!.trim().isNotEmpty)
                  .toList(),
            ),
            emptyTitle: 'No previous tabs',
            emptySubtitle: isOwner
                ? 'Settled or voided customer tabs from all staff will appear here.'
                : 'Your settled or voided customer tabs will appear here.',
            onRefresh: () async => ref.invalidate(allOrdersProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildTabsList({
    required BuildContext context,
    required AsyncValue<List<Order>> asyncOrders,
    required String emptyTitle,
    required String emptySubtitle,
    required Future<void> Function() onRefresh,
    bool showViewPreviousButton = false,
  }) {
    return asyncOrders.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Failed to load tabs: $error',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: context.inkSecondaryColor),
          ),
        ),
      ),
      data: (orders) {
        if (orders.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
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
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.cardBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: context.borderColor),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            size: 30,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          emptyTitle,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: context.inkColor,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          emptySubtitle,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: context.inkSecondaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () => context.go('/'),
                          icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                          label: Text(
                            'New Order / Tab',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                        ),
                        if (showViewPreviousButton) ...[
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: () => _tabController.animateTo(1),
                            icon: const Icon(Icons.history_rounded, size: 16),
                            label: Text(
                              'View Previous Tabs',
                              style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: onRefresh,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: orders.length,
            itemBuilder: (context, index) => OrderCard(order: orders[index]),
          ),
        );
      },
    );
  }
}
