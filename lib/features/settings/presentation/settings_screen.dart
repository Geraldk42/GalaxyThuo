import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_brand.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/security/owner_session_provider.dart';
import '../../../core/security/widgets/change_pin_dialog.dart';
import '../../../core/security/widgets/operator_badge.dart';
import '../../../core/security/widgets/pin_pad_view.dart';
import '../../../core/services/app_package_info.dart';
import '../../../core/services/app_update_service.dart';
import '../../../core/services/release_notes_service.dart';
import '../../../core/sync/sync_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_update_dialog.dart';
import '../../../core/widgets/sync_indicator.dart';
import '../../onboarding/presentation/store_onboarding_screen.dart';
import '../../onboarding/presentation/tutorial_sheet.dart';
import '../../products/data/providers/product_management_provider.dart';
import '../../products/presentation/products_management_screen.dart';
import '../../sell/data/providers/database_provider.dart';
import '../data/providers/payment_methods_provider.dart';
import '../data/providers/tax_settings_provider.dart';
import '../data/providers/theme_provider.dart';
import 'widgets/staff_management_sheet.dart';
import 'widgets/supabase_auth_dialog.dart';
import 'shops_transfers_screen.dart';
import 'owner_consumption_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await AppPackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          final build = info.normalizedBuildNumber;
          _appVersion = build.isNotEmpty
              ? 'Version ${info.version} ($build)'
              : 'Version ${info.version}';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _appVersion = 'Version Unknown');
      }
    }
  }

  Future<void> _manualCheckUpdate() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Checking for updates...'), duration: Duration(seconds: 1)),
    );

    final update = await AppUpdateService.checkForUpdate();
    if (!mounted) return;

    if (update != null) {
      showDialog(
        context: context,
        barrierDismissible: !update.isMandatory,
        builder: (_) => AppUpdateDialog(updateInfo: update),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are on the latest version.')),
      );
    }
  }

  void _showEditTaxRateDialog(BuildContext context, double currentRate) {
    final ctrl = TextEditingController(text: currentRate.toStringAsFixed(currentRate % 1 == 0 ? 0 : 1));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit Tax Rate (%)',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18, color: ctx.inkColor),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter percentage of sales tax / VAT applied to orders:',
              style: GoogleFonts.inter(fontSize: 13, color: ctx.inkSecondaryColor),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.inter(color: ctx.inkColor, fontSize: 14),
              decoration: InputDecoration(
                suffixText: '%',
                hintText: 'e.g. 16.0',
                filled: true,
                fillColor: ctx.elevatedBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
              final parsed = double.tryParse(ctrl.text.trim());
              if (parsed != null && parsed >= 0) {
                ref.read(taxSettingsProvider.notifier).setTaxRate(parsed);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Tax rate updated to ${parsed.toStringAsFixed(1)}%')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Save Rate'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
            const SizedBox(width: 8),
            Text(
              'Reset Local Data?',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.error),
            ),
          ],
        ),
        content: Text(
          'This will permanently wipe local orders, order items, and restore default product inventory on this device.\n\nMake sure your sales have finished syncing to Supabase before proceeding!',
          style: GoogleFonts.inter(fontSize: 13, height: 1.4, color: AppColors.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.inkSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(databaseProvider).clearAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Local database and catalog reset to defaults'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Reset Everything'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUnlocked = ref.watch(ownerSessionProvider);

    // If session is locked, display the secure PIN Pad
    if (!isUnlocked) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
            onPressed: () => context.go('/'),
          ),
          title: Text(
            'Owner Verification',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: AppColors.ink,
            ),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            child: PinPadView(
              title: 'Owner Mode Protected',
              subtitle: 'Enter your 4-digit PIN to access inventory and store settings',
              onCancel: () => context.go('/'),
            ),
          ),
        ),
      );
    }

    // Unlocked Owner Settings View
    final syncState = ref.watch(syncProvider);
    final isTaxEnabled = ref.watch(taxEnabledProvider);
    final taxRate = ref.watch(taxRateProvider);
    final paySettings = ref.watch(paymentMethodsProvider);
    final productsCount = ref.watch(allManagedProductsProvider).value?.length ?? 0;
    final storeProfile = ref.watch(storeProfileProvider).value;
    final activeShop = ref.watch(activeShopProvider);
    final shopsCount = ref.watch(shopsProvider).value?.length ?? 1;
    final pendingTransfers = ref.watch(pendingTransfersCountProvider);
    final staffList = ref.watch(staffDirectoryProvider);
    final currentStaff = ref.watch(currentStaffProvider);
    final supabaseUser = ref.watch(supabaseAuthUserProvider).value ?? Supabase.instance.client.auth.currentUser;
    final isDefaultPinAsync = ref.watch(defaultPinAlertProvider);
    final isDefaultPin = isDefaultPinAsync.value ?? false;
    final lastSynced = syncState.lastSyncedAt;
    final lastSyncedStr = lastSynced != null
        ? DateFormat('dd MMM, hh:mm a').format(lastSynced)
        : 'Not yet';

    final taxRateLabel = taxRate % 1 == 0 ? taxRate.toInt().toString() : taxRate.toStringAsFixed(1);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        // Keep AppBar clean and uncluttered; title is displayed in large iOS style below
        titleSpacing: 16,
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // iOS Large Title: 100% horizontal width, impossible to squeeze or cut
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              'Store Settings',
              style: GoogleFonts.inter(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: context.inkColor,
              ),
            ),
          ),

          // Security Alert Banner: Default PIN in use
          if (isDefaultPin) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7), // Warm amber tint
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_outlined, color: Color(0xFFB45309), size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Default PIN in Use (1234)',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Update your master PIN to secure store settings.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => const ChangePinDialog(),
                      ).then((_) => ref.invalidate(defaultPinAlertProvider));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB45309),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: const Text('Change', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],

          // Shop Profile Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: context.accentTintBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                  ),
                  child: Center(
                    child: Icon(Icons.storefront_rounded, color: AppColors.primary, size: 28),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        storeProfile?.businessName ?? activeShop?.name ?? AppBrand.defaultShopName,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          letterSpacing: -0.3,
                          color: context.inkColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${activeShop?.name ?? "Main"} • KES • Tax: ${isTaxEnabled ? "$taxRateLabel%" : "Off"}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: context.inkSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Catalog & Inventory Inset Card
          _buildSectionHeader('CATALOG & INVENTORY'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.inventory_2_outlined,
              title: 'Manage Product Catalog',
              subtitle: '$productsCount products registered in store',
              trailingBadge: '$productsCount Items',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProductsManagementScreen()),
                );
              },
            ),
            Divider(height: 1, indent: 56, color: context.borderColor),
            _buildRowTile(
              icon: Icons.swap_horiz_rounded,
              title: 'Shops & Stock Transfers',
              subtitle: '$shopsCount shop${shopsCount == 1 ? '' : 's'} • Transfer stock or review requests',
              trailingBadge: pendingTransfers > 0 ? '$pendingTransfers Pending' : '$shopsCount Shops',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ShopsTransfersScreen()),
                );
              },
            ),
            Divider(height: 1, indent: 56, color: context.borderColor),
            _buildRowTile(
              icon: Icons.palette_outlined,
              title: 'Business Profile & Brand Theme',
              subtitle: 'Customize business name, brand color & store onboarding',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const StoreOnboardingScreen()),
                );
              },
            ),
            Divider(height: 1, indent: 56, color: context.borderColor),
            _buildRowTile(
              icon: Icons.fingerprint_rounded,
              title: 'Owner Stock Consumption',
              subtitle: 'Log personal stock usage with biometric/PIN audit trail',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OwnerConsumptionScreen()),
                );
              },
            ),
          ]),
          const SizedBox(height: 24),

          // Appearance (Light / Dark / System)
          _buildSectionHeader('APPEARANCE'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.brightness_6_outlined,
              title: 'Theme Mode',
              subtitle: switch (ref.watch(themeModeProvider)) {
                ThemeMode.light => 'Light Mode',
                ThemeMode.dark => 'Dark Mode',
                ThemeMode.system => 'Match System',
              },
              trailingWidget: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                ],
                selected: {ref.watch(themeModeProvider)},
                onSelectionChanged: (sel) {
                  ref.read(themeModeProvider.notifier).setThemeMode(sel.first);
                },
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // Billing & Tax Preferences Inset Card
          _buildSectionHeader('TAX & BILLING'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.receipt_long_outlined,
              title: 'Apply VAT / Sales Tax',
              subtitle: isTaxEnabled
                  ? '$taxRateLabel% tax applied at checkout'
                  : 'No tax applied to orders',
              trailingWidget: Switch(
                value: isTaxEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (val) {
                  ref.read(taxSettingsProvider.notifier).setTaxEnabled(val);
                },
              ),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.percent_rounded,
              title: 'Configured Tax Rate',
              subtitle: '$taxRateLabel% applicable rate',
              trailingWidget: OutlinedButton(
                onPressed: () => _showEditTaxRateDialog(context, taxRate),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.borderHairline),
                  minimumSize: Size.zero,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  'Edit Rate',
                  style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // Payment Methods Inset Card
          _buildSectionHeader('ACCEPTED PAYMENT METHODS'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.payments_outlined,
              title: 'Cash Payments',
              subtitle: paySettings.cashEnabled ? 'Accepted at checkout' : 'Disabled',
              trailingWidget: Switch(
                value: paySettings.cashEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (_) => ref.read(paymentMethodsProvider.notifier).toggleCash(),
              ),
            ),
            Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.phone_android_rounded,
              title: 'M-Pesa Mobile Money',
              subtitle: paySettings.mpesaEnabled ? 'Accepted at checkout' : 'Disabled',
              trailingWidget: Switch(
                value: paySettings.mpesaEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (_) => ref.read(paymentMethodsProvider.notifier).toggleMpesa(),
              ),
            ),
            Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.credit_card_outlined,
              title: 'Card / POS Terminal',
              subtitle: paySettings.cardEnabled ? 'Accepted at checkout' : 'Disabled',
              trailingWidget: Switch(
                value: paySettings.cardEnabled,
                activeThumbColor: AppColors.primary,
                onChanged: (_) => ref.read(paymentMethodsProvider.notifier).toggleCard(),
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // Staff & Access Control Inset Card
          _buildSectionHeader('STAFF & SECURITY'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.badge_outlined,
              title: 'Manage Staff Accounts',
              subtitle: '${staffList.length} staff profiles configured',
              trailingBadge: '${staffList.length} Staff',
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const StaffManagementSheet(),
                );
              },
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.switch_account_outlined,
              title: 'Switch Active Operator',
              subtitle: 'Active: ${currentStaff.name} (${currentStaff.role.label})',
              onTap: () => showStaffSwitchDialog(context),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.pin_outlined,
              title: 'Change Master PIN',
              subtitle: 'Update your 4-digit security code',
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => const ChangePinDialog(),
                ).then((_) => ref.invalidate(defaultPinAlertProvider));
              },
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.lock_outline_rounded,
              title: 'Lock Owner Mode',
              subtitle: 'Require PIN again on next visit',
              onTap: () {
                ref.read(ownerSessionProvider.notifier).lock();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Owner Mode locked')),
                );
              },
            ),
          ]),
          const SizedBox(height: 24),

          // Cloud & Sync Inset Card
          _buildSectionHeader('CLOUD BACKUP & DATABASE'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.cloud_outlined,
              title: 'Supabase Cloud Link',
              subtitle: supabaseUser != null
                  ? 'Linked: ${supabaseUser.email}'
                  : 'Offline-first • Cloud account link',
              trailingWidget: supabaseUser != null
                  ? OutlinedButton(
                      onPressed: () async {
                        await Supabase.instance.client.auth.signOut();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Signed out • Switched to local offline mode')),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.borderHairline),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Sign Out'),
                    )
                  : ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => SupabaseAuthDialog(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      child: const Text('Link Cloud'),
                    ),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.sync_rounded,
              title: 'Supabase Cloud Sync',
              subtitle: supabaseUser != null
                  ? 'Last synced: $lastSyncedStr'
                  : 'Offline mode • Link account to sync',
              trailingWidget: ElevatedButton(
                onPressed: () {
                  if (supabaseUser == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please link your Supabase account to sync with the cloud')),
                    );
                    showDialog(
                      context: context,
                      builder: (_) => const SupabaseAuthDialog(),
                    );
                    return;
                  }
                  ref.read(syncProvider.notifier).syncNow();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Syncing with Supabase...')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  elevation: 0,
                ),
                child: const Text('Sync Now'),
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // About & Diagnostics Inset Card
          _buildSectionHeader('ABOUT & HELP'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.school_outlined,
              title: 'Interactive App Guide',
              subtitle: 'Replay walkthrough for new cashiers',
              trailingWidget: OutlinedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const TutorialSheet(),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.borderHairline),
                  minimumSize: Size.zero,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Start Tour', style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.newspaper_rounded,
              title: 'Release Notes',
              subtitle: 'Highlights and updates in current build',
              trailingWidget: OutlinedButton(
                onPressed: () => ReleaseNotesService.showCurrentReleaseNotes(context),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.borderHairline),
                  minimumSize: Size.zero,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('View Notes', style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.system_update_alt_rounded,
              title: 'App Version',
              subtitle: _appVersion,
              trailingWidget: OutlinedButton(
                onPressed: _manualCheckUpdate,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.borderHairline),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Text(
                  'Check Updates',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const Divider(height: 1, indent: 54, color: AppColors.borderHairlineSubtle),
            _buildRowTile(
              icon: Icons.bug_report_outlined,
              title: 'Sentry Telemetry',
              subtitle: Sentry.isEnabled ? 'Connected & Monitoring' : 'Disabled',
              trailingWidget: OutlinedButton(
                onPressed: () async {
                  if (Sentry.isEnabled) {
                    final id = await Sentry.captureMessage('Test connection event from GalaxyThuo POS $_appVersion');
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sentry connected! Event ID: ${id.toString().substring(0, 8)}...'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sentry is not active. Configure SENTRY_DSN in build secrets.'),
                        backgroundColor: AppColors.warning,
                      ),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Sentry.isEnabled ? AppColors.success : AppColors.borderHairline),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Text(
                  'Ping Sentry',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: Sentry.isEnabled ? AppColors.success : AppColors.inkSecondary,
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // Danger Zone Inset Card
          _buildSectionHeader('DANGER ZONE'),
          _buildCardContainer([
            _buildRowTile(
              icon: Icons.delete_sweep_outlined,
              title: 'Reset Local Database',
              subtitle: 'Clear offline transactions & restore default catalog',
              iconColor: AppColors.error,
              trailingWidget: ElevatedButton(
                onPressed: () => _showClearDataDialog(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                child: const Text('Reset', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w600,
          fontSize: 12,
          letterSpacing: 0.8,
          color: context.inkMutedColor,
        ),
      ),
    );
  }

  Widget _buildCardContainer(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor, width: 1),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildRowTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    String? trailingBadge,
    Widget? trailingWidget,
    Color? iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (iconColor ?? AppColors.primary).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor ?? AppColors.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        letterSpacing: -0.2,
                        color: context.inkColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: context.inkSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (trailingWidget != null)
                trailingWidget
              else if (trailingBadge != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.blushCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    trailingBadge,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                )
              else
                const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
