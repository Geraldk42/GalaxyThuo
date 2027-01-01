import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../features/onboarding/presentation/tutorial_sheet.dart';
import '../../database/multi_shop_dao.dart';
import '../../providers/multi_shop_provider.dart';
import '../../theme/app_colors.dart';
import '../auth_state_provider.dart';
import 'pin_pad_view.dart';

/// Compact badge displayed in the AppBar showing the currently active operator.
/// Tapping it opens the fast staff switcher dialog.
class OperatorBadge extends ConsumerWidget {
  const OperatorBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentStaff = ref.watch(currentStaffProvider);
    final isOwner = currentStaff.isOwner;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showStaffSwitchDialog(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: isOwner
                ? context.accentTintBg
                : context.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isOwner
                  ? AppColors.primary.withValues(alpha: 0.25)
                  : context.borderColor,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isOwner ? Icons.storefront_rounded : Icons.badge_outlined,
                size: 14,
                color: isOwner ? AppColors.primary : context.inkSecondaryColor,
              ),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 95),
                child: Text(
                  currentStaff.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOwner ? AppColors.primary : context.inkColor,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: 16,
                color: isOwner ? AppColors.primary : context.inkSecondaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fast modal dialog allowing switching between staff accounts via PIN
Future<void> showStaffSwitchDialog(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const StaffSwitchModal(),
  );
}

class StaffSwitchModal extends ConsumerStatefulWidget {
  const StaffSwitchModal({super.key});

  @override
  ConsumerState<StaffSwitchModal> createState() => _StaffSwitchModalState();
}

class _StaffSwitchModalState extends ConsumerState<StaffSwitchModal> {
  StaffMember? _selectedStaff;

  @override
  Widget build(BuildContext context) {
    final allStaff = ref.watch(staffDirectoryProvider).where((s) => s.isActive).toList();
    final current = ref.watch(currentStaffProvider);
    final activeShopId = ref.watch(activeShopIdProvider);
    final shops = ref.watch(shopsProvider).value ?? [];
    final activeShopName = shops.where((s) => s.id == activeShopId).firstOrNull?.name ?? 'Main Shop';

    // If a staff member was chosen, show the PIN pad for verification
    final staff = _selectedStaff;
    if (staff != null) {
      return PinPadView(
        title: 'Switch to ${staff.name}',
        subtitle: 'Enter 4-digit PIN for ${staff.name}',
        customHint: staff.isDefaultPin
            ? (staff.isOwner ? 'Default Owner PIN: 1234' : 'Default Cashier PIN: 0000')
            : null,
        onCancel: () => setState(() => _selectedStaff = null),
        onVerify: (enteredPin) async {
          final success = await ref.read(currentStaffProvider.notifier).switchStaff(
                staffId: staff.id,
                pin: enteredPin,
                activeShopId: activeShopId,
              );
          return success;
        },
        onSuccess: () async {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Logged in as ${staff.name} (${staff.role.label}) ✨'),
              backgroundColor: AppColors.primary,
              duration: const Duration(seconds: 2),
            ),
          );

          if (staff.isCashier) {
            final shouldShow = await TutorialSheet.shouldShowCashierTutorial(staff.id);
            if (shouldShow && context.mounted) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => TutorialSheet(
                  customSteps: TutorialSheet.cashierSteps,
                  customStorageKey: TutorialSheet.cashierStorageKey(staff.id),
                ),
              );
            }
          }
        },
      );
    }

    // Otherwise, list active staff members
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.people_alt_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Switch Operator',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      'Select your profile to start operating',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: allStaff.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final staff = allStaff[index];
                final isCurrent = staff.id == current.id;
                final assignedShopId = staff.shopId ?? MultiShopDao.mainShopId;
                final assignedShopName = shops
                        .where((s) => s.id == assignedShopId)
                        .firstOrNull
                        ?.name ??
                    'Main Shop';
                final isAllowedHere = staff.isOwner || assignedShopId == activeShopId;

                return Opacity(
                  opacity: isAllowedHere ? 1.0 : 0.55,
                  child: InkWell(
                    onTap: () {
                      if (isCurrent) {
                        Navigator.of(context).pop();
                      } else if (!isAllowedHere) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${staff.name} is assigned to $assignedShopName, not $activeShopName.',
                            ),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      } else {
                        setState(() => _selectedStaff = staff);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppColors.primaryLight.withValues(alpha: 0.12)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isCurrent
                              ? AppColors.primary
                              : Colors.grey.shade200,
                          width: isCurrent ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: staff.isOwner
                                ? AppColors.primary.withValues(alpha: 0.12)
                                : Colors.grey.shade100,
                            child: Icon(
                              staff.isOwner ? Icons.storefront_rounded : Icons.badge_outlined,
                              size: 20,
                              color: staff.isOwner ? AppColors.primary : AppColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  staff.name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  staff.isOwner
                                      ? '${staff.role.label} • All Shops'
                                      : '${staff.role.label} • $assignedShopName'
                                          '${isAllowedHere ? '' : ' (Not this shop)'}',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: !isAllowedHere
                                        ? AppColors.error
                                        : (staff.isOwner ? AppColors.primary : AppColors.textMedium),
                                    fontWeight: staff.isOwner || !isAllowedHere
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isCurrent)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Active',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          else
                            Icon(
                              isAllowedHere ? Icons.arrow_forward_ios_rounded : Icons.lock_outline_rounded,
                              size: 14,
                              color: isAllowedHere ? AppColors.textLight : AppColors.error,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
