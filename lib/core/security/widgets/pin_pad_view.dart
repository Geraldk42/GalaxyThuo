import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_colors.dart';
import '../auth_state_provider.dart';
import '../owner_session_provider.dart';

class PinPadView extends ConsumerStatefulWidget {
  final VoidCallback? onSuccess;
  final VoidCallback? onCancel;
  final Future<bool> Function(String pin)? onVerify;
  final String title;
  final String subtitle;
  final String? customHint;

  const PinPadView({
    super.key,
    this.onSuccess,
    this.onCancel,
    this.onVerify,
    this.title = 'Owner Mode PIN',
    this.subtitle = 'Enter 4-digit PIN to access inventory & settings',
    this.customHint,
  });

  @override
  ConsumerState<PinPadView> createState() => _PinPadViewState();
}

class _PinPadViewState extends ConsumerState<PinPadView> {
  String _enteredPin = '';
  bool _hasError = false;

  void _onCancel() {
    HapticFeedback.lightImpact();
    if (widget.onCancel != null) {
      widget.onCancel?.call();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _hasError = false;
        _enteredPin = '';
      });
    }
  }

  void _onKeyPress(String digit) {
    if (_enteredPin.length >= 4) return;

    setState(() {
      _hasError = false;
      _enteredPin += digit;
    });

    HapticFeedback.lightImpact();

    if (_enteredPin.length == 4) {
      _verifyPin();
    }
  }

  void _onBackspace() {
    if (_enteredPin.isEmpty) return;
    setState(() {
      _hasError = false;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _verifyPin() async {
    final verifyFn = widget.onVerify;
    final success = verifyFn != null
        ? await verifyFn(_enteredPin)
        : await ref.read(ownerSessionProvider.notifier).unlock(_enteredPin);
    if (!mounted) return;

    if (success) {
      HapticFeedback.mediumImpact();
      widget.onSuccess?.call();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _hasError = true;
        _enteredPin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Lock Icon badge
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.lock_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            widget.title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: context.inkSecondaryColor,
            ),
          ),
          const SizedBox(height: 24),

          // 4-Dot Indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              final isFilled = index < _enteredPin.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _hasError
                      ? AppColors.error
                      : isFilled
                          ? AppColors.primary
                          : Colors.grey.shade200,
                  border: Border.all(
                    color: _hasError
                        ? AppColors.error
                        : isFilled
                            ? AppColors.primary
                            : Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),

          // Error / Hint Text
          SizedBox(
            height: 20,
            child: _hasError
                ? Text(
                    'Incorrect PIN. Please try again',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  )
                : Text(
                    widget.customHint ??
                        ((ref.watch(defaultPinAlertProvider).value ?? false)
                            ? 'Default Owner PIN on fresh install is 1234'
                            : ''),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.textLight,
                    ),
                  ),
          ),
          const SizedBox(height: 16),

          // 3x4 Circular Number Pad
          _buildKeypad(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        _buildKeyRow(['1', '2', '3']),
        const SizedBox(height: 12),
        _buildKeyRow(['4', '5', '6']),
        const SizedBox(height: 12),
        _buildKeyRow(['7', '8', '9']),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Cancel / Dismiss
            SizedBox(
              width: 68,
              height: 68,
              child: IconButton(
                onPressed: _onCancel,
                icon: const Icon(Icons.close_rounded, size: 24, color: AppColors.textMedium),
              ),
            ),
            _buildNumberKey('0'),
            // Backspace
            SizedBox(
              width: 68,
              height: 68,
              child: IconButton(
                onPressed: _onBackspace,
                icon: const Icon(Icons.backspace_outlined, size: 22, color: AppColors.textDark),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyRow(List<String> keys) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map(_buildNumberKey).toList(),
    );
  }

  Widget _buildNumberKey(String digit) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Material(
        color: AppColors.background,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _onKeyPress(digit),
          splashColor: AppColors.primaryLight.withValues(alpha: 0.3),
          child: Center(
            child: Text(
              digit,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 24,
                color: AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
