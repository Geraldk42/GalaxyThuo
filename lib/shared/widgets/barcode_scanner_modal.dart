import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/services/crash_logger_service.dart';
import '../../core/theme/app_colors.dart';

class BarcodeScannerModal extends StatefulWidget {
  final ValueChanged<String> onBarcodeDetected;

  const BarcodeScannerModal({
    super.key,
    required this.onBarcodeDetected,
  });

  static Future<String?> show(BuildContext context) async {
    String? detected;
    await showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => BarcodeScannerModal(
        onBarcodeDetected: (code) {
          detected = code;
        },
      ),
    );
    return detected;
  }

  @override
  State<BarcodeScannerModal> createState() => _BarcodeScannerModalState();
}

class _BarcodeScannerModalState extends State<BarcodeScannerModal> with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _isDetected = false;
  bool _isStarting = false;
  String? _lastReportedError;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.resumed) {
      _retryCamera();
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (_controller.value.isRunning) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _retryCamera() async {
    if (!mounted || _isStarting) return;
    try {
      _isStarting = true;
      if (!_controller.value.isRunning) {
        await _controller.start();
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[BarcodeScanner] Camera start/retry error: $e');
    } finally {
      _isStarting = false;
    }
  }

  void _handleBarcode(BarcodeCapture capture) {
    if (_isDetected) return;
    final barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final code = barcodes.first.rawValue;
      if (code != null && code.trim().isNotEmpty) {
        setState(() => _isDetected = true);
        HapticFeedback.mediumImpact();
        widget.onBarcodeDetected(code.trim());
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 480),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Camera scanner view
            MobileScanner(
              controller: _controller,
              onDetect: _handleBarcode,
              errorBuilder: (context, error, child) {
                final isPermission = error.errorCode == MobileScannerErrorCode.permissionDenied;
                final rawMsg = error.errorDetails?.message ?? error.errorCode.message;
                final displayMsg = isPermission
                    ? 'Camera permission is required to scan barcodes. Please grant camera access in your settings and tap below.'
                    : (rawMsg.contains('getClass()') || rawMsg.contains('null object reference'))
                        ? 'Scanner camera initialization failed. Please tap retry.'
                        : rawMsg;

                // Log error once per state transition to prevent log flooding
                if (_lastReportedError != '${error.errorCode.name}:$rawMsg') {
                  _lastReportedError = '${error.errorCode.name}:$rawMsg';
                  if (isPermission) {
                    CrashLoggerService.logWarning(
                      'Camera permission denied by user',
                      category: ErrorCategory.permission,
                      context: {'screen': 'barcode_scanner_modal'},
                    );
                  } else {
                    CrashLoggerService.logError(
                      rawMsg,
                      category: ErrorCategory.device,
                      reason: 'Barcode scanner failed to initialize camera',
                      context: {
                        'screen': 'barcode_scanner_modal',
                        'errorCode': error.errorCode.name,
                      },
                    );
                  }
                }

                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          isPermission ? 'Camera Access Needed' : 'Camera Unavailable',
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          displayMsg,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _retryCamera,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(isPermission ? 'Grant / Start Camera' : 'Retry Camera'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.hotPink,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Scanning reticle overlay
            Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.hotPink, width: 2.5),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),

            // Top Header Bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: Colors.black.withValues(alpha: 0.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Scan Barcode',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.flash_on_rounded, color: Colors.white),
                          onPressed: () async {
                            try {
                              await _controller.toggleTorch();
                            } catch (e) {
                              debugPrint('[BarcodeScanner] Toggle torch error: $e');
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Instructions
            Positioned(
              bottom: 16,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Point camera at product barcode or QR code',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
