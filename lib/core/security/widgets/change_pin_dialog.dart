import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_colors.dart';
import '../auth_state_provider.dart';
import '../owner_session_provider.dart';

class ChangePinDialog extends ConsumerStatefulWidget {
  const ChangePinDialog({super.key});

  @override
  ConsumerState<ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<ChangePinDialog> {
  final _oldPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _oldPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _onChange() async {
    final oldPin = _oldPinController.text.trim();
    final newPin = _newPinController.text.trim();
    final confirm = _confirmPinController.text.trim();

    if (oldPin.length != 4 || newPin.length != 4) {
      setState(() => _errorMessage = 'PINs must be exactly 4 digits');
      return;
    }

    if (newPin != confirm) {
      setState(() => _errorMessage = 'New PIN and confirmation do not match');
      return;
    }

    final pinService = ref.read(pinServiceProvider);
    final success = await pinService.changePin(oldPin: oldPin, newPin: newPin);

    if (!mounted) return;

    if (success) {
      final staffList = ref.read(staffDirectoryProvider);
      final owner = staffList.where((s) => s.isOwner).firstOrNull;
      if (owner != null) {
        await ref.read(staffDirectoryProvider.notifier).updateStaffPin(
              staffId: owner.id,
              newPin: newPin,
            );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Owner PIN changed successfully! 🔒'),
          backgroundColor: AppColors.primary,
        ),
      );
    } else {
      setState(() => _errorMessage = 'Current PIN is incorrect');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDefaultPin = ref.watch(defaultPinAlertProvider).value ?? false;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Icon(Icons.password_rounded, color: AppColors.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Change Owner PIN',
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
              'Enter your current 4-digit PIN, then choose a new one.',
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMedium),
            ),
            const SizedBox(height: 16),
            _buildPinField(
              _oldPinController,
              isDefaultPin ? 'Current PIN (1234)' : 'Current PIN',
            ),
            const SizedBox(height: 12),
            _buildPinField(_newPinController, 'New 4-Digit PIN'),
            const SizedBox(height: 12),
            _buildPinField(_confirmPinController, 'Confirm New PIN'),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? '',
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
          onPressed: _onChange,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Update PIN'),
        ),
      ],
    );
  }

  Widget _buildPinField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 4,
      textAlignVertical: TextAlignVertical.center,
      style: GoogleFonts.poppins(
        fontSize: 16,
        letterSpacing: 8,
        fontWeight: FontWeight.w700,
        color: context.inkColor,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 12,
          letterSpacing: 0,
          fontWeight: FontWeight.normal,
          color: context.inkMutedColor,
        ),
        filled: true,
        fillColor: context.elevatedBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.borderColor),
        ),
      ),
    );
  }
}
