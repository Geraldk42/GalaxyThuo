import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_brand.dart';
import '../../../core/database/multi_shop_dao.dart';
import '../../../core/models/shop_models.dart';
import '../../../core/providers/multi_shop_provider.dart';
import '../../../core/security/auth_state_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../settings/presentation/widgets/supabase_auth_dialog.dart';

class StoreOnboardingScreen extends ConsumerStatefulWidget {
  final bool isInitialSetup;
  const StoreOnboardingScreen({super.key, this.isInitialSetup = false});

  @override
  ConsumerState<StoreOnboardingScreen> createState() => _StoreOnboardingScreenState();
}

class _StoreOnboardingScreenState extends ConsumerState<StoreOnboardingScreen> {
  int _step = 0;
  final _businessNameCtrl = TextEditingController();
  final _warehouseNameCtrl = TextEditingController(text: 'Main Store (Warehouse)');
  final _newShopCtrl = TextEditingController();
  final _newShopLocCtrl = TextEditingController();

  String _selectedColorHex = AppColors.brandPresets.first.hex;
  bool _hasWarehouse = true;
  final List<({String name, String? location})> _pendingShops = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(storeProfileProvider).value;
    if (profile != null) {
      _businessNameCtrl.text = profile.businessName;
      _selectedColorHex = profile.themeColorHex;
      _hasWarehouse = profile.hasWarehouse;
    } else {
      _businessNameCtrl.text = AppBrand.defaultShopName;
    }
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _warehouseNameCtrl.dispose();
    _newShopCtrl.dispose();
    _newShopLocCtrl.dispose();
    super.dispose();
  }

  Color get _previewColor {
    final clean = _selectedColorHex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return AppColors.amber;
  }

  Future<void> _finishOnboarding() async {
    final businessName = _businessNameCtrl.text.trim().isEmpty
        ? AppBrand.defaultShopName
        : _businessNameCtrl.text.trim();

    setState(() => _isSaving = true);
    try {
      final controller = ref.read(multiShopControllerProvider);
      final dao = ref.read(multiShopDaoProvider);

      await controller.saveStoreProfile(
        businessName: businessName,
        themeColorHex: _selectedColorHex,
        hasWarehouse: _hasWarehouse,
        onboardingCompleted: true,
      );

      // Configure main location as Warehouse or Retail Shop
      final shops = await dao.getAllShops();
      final mainShop = shops.where((s) => s.isMain).firstOrNull;
      if (mainShop != null) {
        await controller.renameShop(
          id: mainShop.id,
          name: _hasWarehouse
              ? (_warehouseNameCtrl.text.trim().isEmpty
                  ? 'Main Store (Warehouse)'
                  : _warehouseNameCtrl.text.trim())
              : businessName,
          location: mainShop.location,
          shopType: _hasWarehouse ? ShopType.warehouse : ShopType.shop,
        );
      }

      // Create any retail shops added in Step 2
      for (final s in _pendingShops) {
        await controller.createShop(
          name: s.name,
          location: s.location,
          shopType: ShopType.shop,
        );
      }

      // If warehouse-only and no retail shop exists yet, ensure at least one retail shop exists
      if (_hasWarehouse && _pendingShops.isEmpty) {
        final updatedShops = await dao.getAllShops();
        final hasRetail = updatedShops.any((s) => !s.isWarehouse);
        if (!hasRetail) {
          await controller.createShop(
            name: '$businessName — Main Shop',
            location: 'Retail Counter',
            shopType: ShopType.shop,
          );
        }
      }

      // Switch owner active view to first retail shop if available
      final finalShops = await dao.getAllShops();
      final firstRetail = finalShops.where((s) => !s.isWarehouse).firstOrNull;
      if (firstRetail != null) {
        ref.read(ownerSelectedShopIdProvider.notifier).state = firstRetail.id;
      } else {
        ref.read(ownerSelectedShopIdProvider.notifier).state = MultiShopDao.mainShopId;
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$businessName is ready on ${AppBrand.appName}!'),
          backgroundColor: _previewColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supabaseUser =
        ref.watch(supabaseAuthUserProvider).value ?? Supabase.instance.client.auth.currentUser;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        leading: widget.isInitialSetup
            ? null
            : IconButton(
                icon: Icon(Icons.close_rounded, color: context.inkColor),
                onPressed: () => Navigator.of(context).pop(),
              ),
        title: Text(
          '${AppBrand.appName} Store Setup',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.inkColor,
          ),
        ),
        actions: [
          if (widget.isInitialSetup)
            TextButton(
              onPressed: () async {
                await ref.read(multiShopControllerProvider).saveStoreProfile(
                      businessName: _businessNameCtrl.text.trim().isEmpty
                          ? AppBrand.defaultShopName
                          : _businessNameCtrl.text.trim(),
                      themeColorHex: _selectedColorHex,
                      hasWarehouse: _hasWarehouse,
                      onboardingCompleted: true,
                    );
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text('Skip', style: GoogleFonts.inter(color: context.inkSecondaryColor)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: List.generate(2, (i) {
                final active = i <= _step;
                return Expanded(
                  child: Container(
                    height: 5,
                    margin: EdgeInsets.only(right: i < 1 ? 8 : 0),
                    decoration: BoxDecoration(
                      color: active ? _previewColor : context.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_step == 0) _buildStep1BrandAndTheme(supabaseUser),
                if (_step == 1) _buildStep2WarehouseAndShops(),
              ],
            ),
          ),

          // Bottom Navigation
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Row(
              children: [
                if (_step > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSaving
                        ? null
                        : () {
                            if (_step < 1) {
                              setState(() => _step++);
                            } else {
                              _finishOnboarding();
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _previewColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      _isSaving
                          ? 'Setting up...'
                          : (_step < 1 ? 'Continue' : 'Finish Setup'),
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1BrandAndTheme(User? supabaseUser) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '1. Business & Brand Theme',
          style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: context.inkColor),
        ),
        const SizedBox(height: 6),
        Text(
          'Customize your business name and pick a brand color. It syncs to your Store Owner account across all devices.',
          style: GoogleFonts.inter(fontSize: 13, color: context.inkSecondaryColor),
        ),
        const SizedBox(height: 18),

        // Cloud Sync shortcut for existing owners
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              Icon(
                supabaseUser != null ? Icons.cloud_done_rounded : Icons.cloud_outlined,
                color: _previewColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supabaseUser != null ? 'Cloud Account Linked' : 'Already have a Store Owner account?',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: context.inkColor),
                    ),
                    Text(
                      supabaseUser != null
                          ? (supabaseUser.email ?? 'Synced')
                          : 'Sign in to restore your brand color, shops & catalog',
                      style: GoogleFonts.inter(fontSize: 11.5, color: context.inkSecondaryColor),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const SupabaseAuthDialog(),
                  ).then((_) {
                    final refreshed = ref.read(storeProfileProvider).value;
                    if (refreshed != null && mounted) {
                      setState(() {
                        _businessNameCtrl.text = refreshed.businessName;
                        _selectedColorHex = refreshed.themeColorHex;
                        _hasWarehouse = refreshed.hasWarehouse;
                      });
                    }
                  });
                },
                child: Text(
                  supabaseUser != null ? 'Account' : 'Sign In',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: _previewColor),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Business Name',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: context.inkColor),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _businessNameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'e.g. Savannah Mart, Thuo Lounge',
            filled: true,
            fillColor: context.cardBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 22),

        Text(
          'Pick Your Brand Color',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: context.inkColor),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: AppColors.brandPresets.map((preset) {
            final isSelected = preset.hex.toUpperCase() == _selectedColorHex.toUpperCase();
            return GestureDetector(
              onTap: () {
                setState(() => _selectedColorHex = preset.hex);
                AppColors.applyBrandColor(preset.color);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? preset.color.withValues(alpha: 0.14) : context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? preset.color : context.borderColor,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(color: preset.color, shape: BoxShape.circle),
                      child: isSelected
                          ? const Icon(Icons.check, size: 12, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      preset.name,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: context.inkColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2WarehouseAndShops() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '2. Main Store & Retail Shops',
          style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w800, color: context.inkColor),
        ),
        const SizedBox(height: 6),
        Text(
          'Set up your central Main Store (Warehouse) where bulk stock arrives, plus the retail shops you dispatch stock to.',
          style: GoogleFonts.inter(fontSize: 13, color: context.inkSecondaryColor),
        ),
        const SizedBox(height: 18),

        SwitchListTile.adaptive(
          value: _hasWarehouse,
          activeTrackColor: _previewColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          tileColor: context.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.borderColor),
          ),
          title: Text(
            'Use a Main Store (Warehouse)',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14, color: context.inkColor),
          ),
          subtitle: Text(
            'Warehouse-only for bulk stock & dispatching to shops (owner consumption still works here)',
            style: GoogleFonts.inter(fontSize: 12, color: context.inkSecondaryColor),
          ),
          onChanged: (v) => setState(() => _hasWarehouse = v),
        ),

        if (_hasWarehouse) ...[
          const SizedBox(height: 14),
          Text(
            'Main Store (Warehouse) Name',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: context.inkColor),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _warehouseNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Main Store (Warehouse)',
              filled: true,
              fillColor: context.cardBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],

        const SizedBox(height: 20),
        Text(
          'Add Retail Shops',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: context.inkColor),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newShopCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Shop name (e.g. Branch 1)',
                  filled: true,
                  fillColor: context.cardBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  final name = _newShopCtrl.text.trim();
                  if (name.isEmpty) return;
                  setState(() {
                    _pendingShops.add((
                      name: name,
                      location: _newShopLocCtrl.text.trim().isEmpty ? null : _newShopLocCtrl.text.trim(),
                    ));
                    _newShopCtrl.clear();
                    _newShopLocCtrl.clear();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _previewColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Add'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_pendingShops.isNotEmpty)
          ..._pendingShops.asMap().entries.map((entry) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: Icon(Icons.storefront_rounded, color: _previewColor),
                title: Text(entry.value.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                  onPressed: () => setState(() => _pendingShops.removeAt(entry.key)),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        Text(
          'You can add products & custom categories anytime in Settings → Manage Product Catalog.',
          style: GoogleFonts.inter(fontSize: 12, color: context.inkMutedColor),
        ),
      ],
    );
  }
}
