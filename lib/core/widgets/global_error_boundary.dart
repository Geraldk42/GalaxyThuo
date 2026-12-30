import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/crash_logger_service.dart';
import '../theme/app_colors.dart';

/// Global error boundary widget complying with GK42 Tier 4 Global Crash Boundary.
///
/// Catches unhandled widget build and rendering errors, reassuring the user that
/// their local database and sales are intact, and provides single-tap recovery
/// and diagnostic copy actions.
class GlobalErrorBoundary extends StatelessWidget {
  final FlutterErrorDetails details;
  final VoidCallback? onReset;

  const GlobalErrorBoundary({
    super.key,
    required this.details,
    this.onReset,
  });

  /// Custom builder to register in [main.dart] via [ErrorWidget.builder].
  static Widget errorWidgetBuilder(FlutterErrorDetails details) {
    CrashLoggerService.recordFlutterError(details);
    return GlobalErrorBoundary(details: details);
  }

  void _copyDiagnostics(BuildContext context) {
    final diagnosticText = 'Error: ${details.exceptionAsString()}\n\n'
        'Summary: ${details.summary}\n\n'
        'Stack:\n${details.stack}';

    Clipboard.setData(ClipboardData(text: diagnosticText));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          'Diagnostic report copied to clipboard',
          style: GoogleFonts.inter(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      debugPrint('GlobalErrorBoundary caught error: ${details.exceptionAsString()}');
    }

    return Material(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderHairline, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Soft badge with clean vector glyph (GK42 standard: strictly no emojis in structural chrome)
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.blushCard,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.pause_circle_outline_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // GK42 Calm Diagnosis Headline
                Text(
                  'GalaxyThuo encountered an unexpected pause',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.ink,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),

                // GK42 Contextual Cause & Data Protection Guarantee
                Text(
                  'Your stored database and local sales are intact. You can safely restart the app or copy the diagnostic report for support.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.inkSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),

                // Primary Recovery Action: Restart / Back to store
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (onReset != null) {
                        onReset?.call();
                      } else {
                        Navigator.maybeOf(context)?.popUntil((route) => route.isFirst);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Restart Application',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Secondary Action: Copy Diagnostics
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _copyDiagnostics(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.borderHairline, width: 1),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Copy Diagnostics',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
