import '../../../core/security/widgets/operator_badge.dart';
import '../../../core/widgets/sync_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../data/providers/orders_provider.dart';
import 'widgets/order_card.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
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
    final activeFilter = ref.watch(orderPaymentFilterProvider);
    final todayOrdersAsync = ref.watch(filteredTodayOrdersProvider);
    final allOrdersAsync = ref.watch(filteredAllOrdersProvider);

    // Calculate today's summary stats (paid orders only)
    final rawTodayPaid = (ref.watch(todayOrdersProvider).value ?? [])
        .where((o) => o.status != 'voided' && o.status != 'pending')
        .toList();
    final todayRevenue = rawTodayPaid.fold(0.0, (sum, o) => sum + o.total);
    final todayCount = rawTodayPaid.length;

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
              'Orders History',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: -0.3,
                color: context.inkColor,
              ),
            ),
            if (todayCount > 0)
              Text(
                'Today: ${formatPrice(todayRevenue)} ($todayCount sales)',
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
          unselectedLabelColor: AppColors.textLight,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14),
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: [
            Tab(text: 'Today ($todayCount)'),
            const Tab(text: 'All Time'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filter pills row (Dynamic Full-Width Row)
          Container(
            color: context.cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SizedBox(
              height: 36,
              child: Row(
                children: OrderPaymentFilter.values.map((filter) {
                  final isSelected = activeFilter == filter;
                  final isLast = filter == OrderPaymentFilter.values.last;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: isLast ? 0 : 6),
                      child: GestureDetector(
                        onTap: () {
                          ref.read(orderPaymentFilterProvider.notifier).state = filter;
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeInOut,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : context.scaffoldBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : context.borderColor,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                filter.label,
                                maxLines: 1,
                                style: GoogleFonts.inter(
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  fontSize: 12,
                                  color: isSelected ? Colors.white : context.inkSecondaryColor,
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
            ),
          ),
          // Shop Filter Row (Store Owner with multiple shops)
          Builder(
            builder: (context) {
              final isOwner = ref.watch(isOwnerProvider);
              final shops = ref.watch(shopsProvider).value ?? [];
              if (!isOwner || shops.length <= 1) return const SizedBox.shrink();
              final selectedShop = ref.watch(orderShopFilterProvider);
              return Container(
                color: context.cardBg,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('All Shops'),
                        selected: selectedShop == null,
                        onSelected: (_) => ref.read(orderShopFilterProvider.notifier).state = null,
                        selectedColor: AppColors.primary.withValues(alpha: 0.16),
                      ),
                    ),
                    ...shops.map((s) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(s.name),
                            selected: selectedShop == s.id,
                            onSelected: (_) => ref.read(orderShopFilterProvider.notifier).state = s.id,
                            selectedColor: AppColors.primary.withValues(alpha: 0.16),
                          ),
                        )),
                  ],
                ),
              );
            },
          ),

          // Orders tab view
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOrdersList(
                  asyncOrders: todayOrdersAsync,
                  emptyTitle: 'No orders yet today',
                  emptySubtitle: 'Ring up a customer to see today’s sales appear here!',
                  showPreviousDaysButton: true,
                  onRefresh: () async {
                    ref.invalidate(todayOrdersProvider);
                  },
                ),
                _buildOrdersList(
                  asyncOrders: allOrdersAsync,
                  emptyTitle: 'No orders recorded',
                  emptySubtitle: 'All past orders will be preserved safely offline.',
                  onRefresh: () async {
                    ref.invalidate(allOrdersProvider);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList({
    required AsyncValue<List<Order>> asyncOrders,
    required String emptyTitle,
    required String emptySubtitle,
    required Future<void> Function() onRefresh,
    bool showPreviousDaysButton = false,
  }) {
    return asyncOrders.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                'Failed to load orders',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 6),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.textLight, fontSize: 12),
              ),
            ],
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
                          child: const Text('🥂', style: TextStyle(fontSize: 32)),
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
                          icon: const Icon(Icons.point_of_sale_rounded, size: 18),
                          label: Text(
                            'Ring Up a Sale',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                        ),
                        if (showPreviousDaysButton) ...[
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: () => _tabController.animateTo(1),
                            icon: const Icon(Icons.history_rounded, size: 16),
                            label: Text(
                              'View Previous Days',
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
            itemCount: orders.length + (showPreviousDaysButton ? 1 : 0),
            itemBuilder: (context, index) {
              if (showPreviousDaysButton && index == orders.length) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: () => _tabController.animateTo(1),
                      icon: const Icon(Icons.history_rounded, size: 16),
                      label: Text(
                        'View Previous Days',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ),
                );
              }
              return OrderCard(order: orders[index]);
            },
          ),
        );
      },
    );
  }
}
