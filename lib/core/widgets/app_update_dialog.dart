import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_update_service.dart';
import '../services/crash_logger_service.dart';
import '../theme/app_colors.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo updateInfo;

  const AppUpdateDialog({super.key, required this.updateInfo});

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  StreamSubscription<OtaEvent>? _otaSubscription;
  bool _isDownloading = false;
  bool _isInstalling = false;
  int _downloadProgress = 0;
  String? _errorMessage;

  @override
  void dispose() {
    _otaSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startOtaUpdate() async {
    setState(() {
      _isDownloading = true;
      _isInstalling = false;
      _downloadProgress = 0;
      _errorMessage = null;
    });

    final uri = Uri.tryParse(widget.updateInfo.apkUrl);
    if (uri == null || !uri.hasScheme) {
      setState(() {
        _isDownloading = false;
        _errorMessage = 'Invalid update download link.';
      });
      return;
    }

    // Pre-flight check: verify HTTP availability before handing off to native OtaUpdate plugin.
    // This strictly avoids native crashes caused by ota_update passing 404 HTML to PackageInstaller.
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.headUrl(uri);
      final response = await request.close();
      if (response.statusCode >= 400) {
        // If HEAD fails or is rejected by CDN, test via Range GET
        final getReq = await client.getUrl(uri);
        getReq.headers.add('Range', 'bytes=0-10');
        final getResp = await getReq.close();
        if (getResp.statusCode >= 400) {
          final errorMsg = 'Update file is not available on server (HTTP ${getResp.statusCode}).';
          CrashLoggerService.recordCrash(
            errorMsg,
            StackTrace.current,
            reason: 'OTA preflight HTTP ${getResp.statusCode} for ${widget.updateInfo.apkUrl}',
            fatal: false,
          );
          if (mounted) {
            setState(() {
              _isDownloading = false;
              _errorMessage = errorMsg;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('OTA pre-flight check skipped or timed out: $e');
    } finally {
      client.close();
    }

    try {
      final stream = OtaUpdate().execute(
        widget.updateInfo.apkUrl,
        destinationFilename: 'galaxythuo_${widget.updateInfo.versionCode}.apk',
      );

      _otaSubscription = stream.listen(
        (OtaEvent event) {
          if (!mounted) return;

          switch (event.status) {
            case OtaStatus.DOWNLOADING:
              final percent = int.tryParse(event.value ?? '0') ?? _downloadProgress;
              setState(() {
                _isDownloading = true;
                _downloadProgress = percent.clamp(0, 100);
              });
              break;

            case OtaStatus.INSTALLING:
            case OtaStatus.INSTALLATION_DONE:
              setState(() {
                _isDownloading = false;
                _isInstalling = true;
                _downloadProgress = 100;
              });
              break;

            case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
              setState(() {
                _isDownloading = false;
                _errorMessage = 'Install permission not granted. Please enable install unknown apps.';
              });
              break;

            case OtaStatus.DOWNLOAD_ERROR:
            case OtaStatus.CHECKSUM_ERROR:
            case OtaStatus.INTERNAL_ERROR:
            case OtaStatus.INSTALLATION_ERROR:
            case OtaStatus.ALREADY_RUNNING_ERROR:
            case OtaStatus.CANCELED:
              setState(() {
                _isDownloading = false;
                _errorMessage = 'Download failed (${event.value ?? event.status.name}).';
              });
              break;
          }
        },
        onError: (e, stack) {
          CrashLoggerService.recordCrash(
            e,
            stack,
            reason: 'OTA download stream error for ${widget.updateInfo.apkUrl}',
            fatal: false,
          );
          if (!mounted) return;
          setState(() {
            _isDownloading = false;
            _errorMessage = 'OTA Error: $e';
          });
        },
      );
    } catch (e, stack) {
      CrashLoggerService.recordCrash(
        e,
        stack,
        reason: 'OTA execute invocation error for ${widget.updateInfo.apkUrl}',
        fatal: false,
      );
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = 'Could not start in-app update: $e';
      });
    }
  }

  Future<void> _launchBrowserFallback() async {
    final uri = Uri.parse(widget.updateInfo.apkUrl);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open download link.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error launching download: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.updateInfo.releaseNotes;
    final errMsg = _errorMessage;

    return PopScope(
      canPop: !widget.updateInfo.isMandatory && !_isDownloading && !_isInstalling,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header Icon
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _isInstalling ? '📦' : (_isDownloading ? '⏳' : '🚀'),
                  style: const TextStyle(fontSize: 32),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                _isInstalling
                    ? 'Installing Update...'
                    : (_isDownloading ? 'Downloading Update...' : 'New Update Available!'),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Version ${widget.updateInfo.versionName}',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Release notes (when not downloading)
              if (!_isDownloading &&
                  !_isInstalling &&
                  notes != null &&
                  notes.isNotEmpty) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "What's New:",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 120),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      notes,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textMedium,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Downloading Progress UI
              if (_isDownloading) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _downloadProgress > 0 ? _downloadProgress / 100.0 : null,
                    minHeight: 10,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$_downloadProgress%',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Installing UI
              if (_isInstalling) ...[
                const SizedBox(height: 8),
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 12),
                Text(
                  'Opening Android package installer...',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Error notification
              if (errMsg != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errMsg,
                          style: GoogleFonts.inter(fontSize: 12, color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Action Buttons
              if (!_isDownloading && !_isInstalling) ...[
                Row(
                  children: [
                    if (!widget.updateInfo.isMandatory) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            'Later',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _startOtaUpdate,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          _errorMessage != null ? 'Retry In-App' : 'Update Now',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _launchBrowserFallback,
                    icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                    label: Text(
                      'Download via Browser instead',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

