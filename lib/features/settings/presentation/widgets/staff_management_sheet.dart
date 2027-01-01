import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/security/auth_state_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Modal bottom sheet for the store owner to view, add, and manage staff accounts
class StaffManagementSheet extends ConsumerWidget {
  const StaffManagementSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffList = ref.watch(staffDirectoryProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Staff & Permissions',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Manage store operators and fast 4-digit PINs',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => _showAddStaffDialog(context, ref),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Staff'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Staff members list
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: staffList.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final staff = staffList[index];
                return _StaffTile(staff: staff);
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showAddStaffDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => const _AddStaffDialog(),
    );
  }
}

class _StaffTile extends ConsumerWidget {
  final StaffMember staff;
  const _StaffTile({required this.staff});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: staff.isActive ? Colors.grey.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: staff.isOwner
              ? AppColors.primary.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: staff.isOwner
                ? AppColors.primaryLight.withValues(alpha: 0.15)
                : Colors.blueGrey.shade100,
            child: Text(
              staff.isOwner ? '👑' : '💼',
              style: const TextStyle(fontSize: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      staff.name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: staff.isActive ? AppColors.textDark : AppColors.textLight,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: staff.isOwner
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        staff.role.label,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: staff.isOwner ? AppColors.primary : AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  staff.isActive ? 'Active Operator' : 'Disabled',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: staff.isActive ? Colors.green.shade700 : AppColors.textLight,
                  ),
                ),
                if (staff.isCashier)
                  Builder(
                    builder: (context) {
                      final shops = ref.watch(shopsProvider).value ?? [];
                      final shopName = shops
                              .where((s) => s.id == staff.shopId)
                              .firstOrNull
                              ?.name ??
                          (shops.where((s) => s.isMain).firstOrNull?.name ?? 'Main Shop');
                      return Text(
                        'Shop: $shopName',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit Staff Details',
            icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.primary),
            onPressed: () => _showEditStaffDialog(context, ref, staff),
          ),
          IconButton(
            tooltip: 'Change PIN',
            icon: const Icon(Icons.key_rounded, size: 20, color: AppColors.primary),
            onPressed: () => _showResetPinDialog(context, ref, staff),
          ),
          if (!staff.isOwner)
            Switch(
              value: staff.isActive,
              activeThumbColor: AppColors.primary,
              onChanged: (_) {
                ref.read(staffDirectoryProvider.notifier).toggleStaffActive(staff.id);
              },
            ),
        ],
      ),
    );
  }

  void _showEditStaffDialog(BuildContext context, WidgetRef ref, StaffMember staff) {
    final shops = ref.read(shopsProvider).value ?? [];
    final nameCtrl = TextEditingController(text: staff.name);
    StaffRole selectedRole = staff.role;
    String? selectedShopId = staff.shopId ?? (shops.isNotEmpty ? shops.first.id : null);
    final isPrimaryOwner = staff.id == 'staff-owner';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: ctx.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Edit Staff — ${staff.name}',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    filled: true,
                    fillColor: ctx.elevatedBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                if (!isPrimaryOwner) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<StaffRole>(
                    initialValue: selectedRole,
                    dropdownColor: ctx.cardBg,
                    decoration: InputDecoration(
                      labelText: 'Role',
                      filled: true,
                      fillColor: ctx.elevatedBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: StaffRole.cashier, child: Text('Cashier')),
                      DropdownMenuItem(value: StaffRole.owner, child: Text('Store Owner')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedRole = val);
                    },
                  ),
                ],
                if (selectedRole == StaffRole.cashier && shops.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: shops.any((s) => s.id == selectedShopId) ? selectedShopId : shops.first.id,
                    dropdownColor: ctx.cardBg,
                    decoration: InputDecoration(
                      labelText: 'Assigned Shop (One Shop)',
                      filled: true,
                      fillColor: ctx.elevatedBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: shops
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                        .toList(),
                    onChanged: (val) => setDialogState(() => selectedShopId = val),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref.read(staffDirectoryProvider.notifier).updateStaffDetails(
                      staffId: staff.id,
                      name: nameCtrl.text.trim(),
                      role: selectedRole,
                      shopId: selectedRole == StaffRole.cashier ? selectedShopId : null,
                      updateShop: true,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Updated ${nameCtrl.text.trim()}')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetPinDialog(BuildContext context, WidgetRef ref, StaffMember staff) {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();
    bool obscurePin = true;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Reset PIN for ${staff.name}',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pinController,
                obscureText: obscurePin,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'New 4-digit PIN',
                  counterText: '',
                  suffixIcon: IconButton(
                    tooltip: obscurePin ? 'Show PIN' : 'Hide PIN',
                    icon: Icon(
                      obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => obscurePin = !obscurePin),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmController,
                obscureText: obscurePin,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'Confirm New PIN',
                  counterText: '',
                  suffixIcon: IconButton(
                    tooltip: obscurePin ? 'Show PIN' : 'Hide PIN',
                    icon: Icon(
                      obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => obscurePin = !obscurePin),
                  ),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMsg ?? '',
                  style: GoogleFonts.inter(color: Colors.red, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final pin = pinController.text.trim();
                final confirm = confirmController.text.trim();
                if (pin.length != 4 || int.tryParse(pin) == null) {
                  setState(() => errorMsg = 'PIN must be 4 digits');
                  return;
                }
                if (pin != confirm) {
                  setState(() => errorMsg = 'PINs do not match');
                  return;
                }

                await ref.read(staffDirectoryProvider.notifier).updateStaffPin(
                      staffId: staff.id,
                      newPin: pin,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('PIN updated for ${staff.name}! 🔑')),
                  );
                }
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddStaffDialog extends ConsumerStatefulWidget {
  const _AddStaffDialog();

  @override
  ConsumerState<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends ConsumerState<_AddStaffDialog> {
  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  StaffRole _selectedRole = StaffRole.cashier;
  String? _selectedShopId;
  bool _obscurePin = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final pin = _pinController.text.trim();

    if (name.isEmpty) {
      setState(() => _error = 'Staff name is required');
      return;
    }
    if (pin.length != 4 || int.tryParse(pin) == null) {
      setState(() => _error = 'PIN must be exactly 4 digits');
      return;
    }

    await ref.read(staffDirectoryProvider.notifier).addStaff(
          name: name,
          role: _selectedRole,
          pin: pin,
          shopId: _selectedRole == StaffRole.cashier ? _selectedShopId : null,
        );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $name (${_selectedRole.label}) to staff directory! 🎉'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Icon(Icons.person_add_rounded, color: AppColors.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Add Staff Member',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter staff profile name and assigned 4-digit PIN.',
              style: GoogleFonts.inter(fontSize: 12, color: context.inkSecondaryColor),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Full Name',
                labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                hintText: 'e.g. Mary Wanjiku',
                hintStyle: GoogleFonts.inter(color: context.inkMutedColor),
                filled: true,
                fillColor: context.elevatedBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<StaffRole>(
              initialValue: _selectedRole,
              dropdownColor: context.cardBg,
              style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Assigned Role',
                labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                filled: true,
                fillColor: context.elevatedBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: StaffRole.cashier,
                  child: Text('Cashier (Sell & Orders only)'),
                ),
                DropdownMenuItem(
                  value: StaffRole.owner,
                  child: Text('Store Owner (Full Access)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedRole = val);
              },
            ),
            if (_selectedRole == StaffRole.cashier) ...[
              const SizedBox(height: 14),
              Builder(
                builder: (context) {
                  final shops = ref.watch(shopsProvider).value ?? [];
                  if (shops.isEmpty) return const SizedBox.shrink();
                  _selectedShopId ??= shops.first.id;
                  return DropdownButtonFormField<String>(
                    initialValue: shops.any((s) => s.id == _selectedShopId) ? _selectedShopId : shops.first.id,
                    dropdownColor: context.cardBg,
                    style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Assigned Shop',
                      labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                      filled: true,
                      fillColor: context.elevatedBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                    ),
                    items: shops
                        .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedShopId = val),
                  );
                },
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _pinController,
              obscureText: _obscurePin,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: GoogleFonts.inter(color: context.inkColor, fontSize: 14),
              decoration: InputDecoration(
                labelText: '4-Digit Login PIN',
                labelStyle: GoogleFonts.inter(color: context.inkSecondaryColor),
                hintText: 'e.g. 5678',
                hintStyle: GoogleFonts.inter(color: context.inkMutedColor),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _obscurePin ? 'Show PIN' : 'Hide PIN',
                  icon: Icon(
                    _obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscurePin = !_obscurePin),
                ),
                filled: true,
                fillColor: context.elevatedBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.borderColor),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error ?? '',
                style: GoogleFonts.inter(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Create Account'),
        ),
      ],
    );
  }
}
