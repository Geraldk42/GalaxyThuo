import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/constants/app_brand.dart';
import 'core/providers/multi_shop_provider.dart';
import 'core/security/auth_state_provider.dart';
import 'core/services/app_update_service.dart';
import 'core/sync/sync_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_update_dialog.dart';
import 'core/widgets/offline_banner.dart';
import 'features/sell/presentation/sell_screen.dart';
import 'features/checkout/presentation/checkout_screen.dart';
import 'features/orders/presentation/orders_screen.dart';
import 'features/orders/presentation/tabs_screen.dart';
import 'features/reports/presentation/reports_screen.dart';
import 'features/settings/data/providers/theme_provider.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/splash/presentation/splash_screen.dart';

/// Helper to trigger GoRouter re-evaluation when staff/role changes
class _RouterAuthNotifier extends ChangeNotifier {
  _RouterAuthNotifier(Ref ref) {
    ref.listen<StaffMember>(currentStaffProvider, (_, _) {
      notifyListeners();
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = _RouterAuthNotifier(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isOwner = ref.read(isOwnerProvider);
      final loc = state.matchedLocation;
      // Cashiers can only access Sell, Orders, and Checkout
      if (!isOwner && (loc.startsWith('/reports') || loc.startsWith('/settings'))) {
        return '/';
      }
      return null;
    },
    routes: [
      // Splash screen route (initial launch)
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _MainScaffold(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (_, _) => const SellScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/tabs', builder: (_, _) => const TabsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          ]),
        ],
      ),
      // Checkout is outside the shell — no bottom nav bar
      GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
    ],
  );
});

class GalaxyThuoApp extends ConsumerWidget {
  const GalaxyThuoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final profileAsync = ref.watch(storeProfileProvider);
    final businessName = profileAsync.value?.businessName;

    return MaterialApp.router(
      title: businessName != null && businessName.isNotEmpty
          ? '$businessName • ${AppBrand.appName}'
          : AppBrand.appFullName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

// ── Main scaffold with persistent bottom nav & offline/update support ─────────
class _MainScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell shell;
  const _MainScaffold({required this.shell});

  @override
  ConsumerState<_MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<_MainScaffold> {
  @override
  void initState() {
    super.initState();
    // Check for updates on startup
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
  }

  Future<void> _checkUpdate() async {
    final updateInfo = await AppUpdateService.checkForUpdate();
    if (updateInfo != null && mounted) {
      showDialog(
        context: context,
        barrierDismissible: !updateInfo.isMandatory,
        builder: (_) => AppUpdateDialog(updateInfo: updateInfo),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(isOwnerProvider);

    // If active operator switches to cashier while viewing Reports/Settings, snap back to Sell
    ref.listen<bool>(isOwnerProvider, (prev, current) {
      if (!current && widget.shell.currentIndex >= 3) {
        widget.shell.goBranch(0);
      }
    });

    final destinations = [
      _dest(Icons.storefront_outlined, Icons.storefront_rounded, 'Sell'),
      _dest(Icons.table_restaurant_outlined, Icons.table_restaurant_rounded, 'Tabs'),
      _dest(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Orders'),
      if (isOwner) ...[
        _dest(Icons.bar_chart_outlined, Icons.bar_chart_rounded, 'Reports'),
        _dest(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
      ],
    ];

    final effectiveIndex = isOwner
        ? widget.shell.currentIndex
        : (widget.shell.currentIndex > 2 ? 0 : widget.shell.currentIndex);

    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: isOffline
                ? MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: widget.shell,
                  )
                : widget.shell,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: effectiveIndex,
          onDestinationSelected: (i) => widget.shell.goBranch(
            i,
            initialLocation: i == effectiveIndex,
          ),
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          height: 68,
          destinations: destinations,
        ),
      ),
    );
  }

  NavigationDestination _dest(IconData icon, IconData activeIcon, String label) =>
      NavigationDestination(icon: Icon(icon), selectedIcon: Icon(activeIcon), label: label);
}
