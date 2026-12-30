import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import 'app_package_info.dart';

class ReleaseNoteEntry {
  final String version;
  final String date;
  final List<String> highlights;

  const ReleaseNoteEntry({
    required this.version,
    required this.date,
    required this.highlights,
  });
}

class ReleaseNotesService {
  static const _lastSeenVersionKey = 'last_seen_app_version_code';
  static const _storage = FlutterSecureStorage();

  static const List<ReleaseNoteEntry> releases = [
    ReleaseNoteEntry(
      version: '1.1.1',
      date: 'September 2026',
      highlights: [
        '📊 Profit & Margins Calculator: Track daily, weekly & monthly expenses with dynamic net profit calculation and CSV/PDF export',
        '🔒 Multi-Store Air-Gap: Complete data isolation ensuring unlinked offline devices never access or alter cloud store data',
        '⚡ Instant Cold Start: Eliminated redundant secondary splash screen for immediate app launch',
        '✨ Clean Sell Interface: Polished floating cart experience without phantom navigation containers',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.1.0',
      date: 'September 2026',
      highlights: [
        '🎨 UI Overhaul: Clean typography, floating cart bar, and responsive catalog layout',
        '🍬 Brand Visual Identity: Custom confectionery 3D ribbon app icon & instant native splash screen',
        '📊 Executive Analytics: Redesigned KPI metrics, ranked best-sellers & proportional payment breakdown',
        '📳 Targeted POS Haptics: Precise Android physical feedback for barcode scans, PIN entry & sales',
        '🛡️ Inventory Hardening: Enforced stock limits, race-condition pre-checks & permanent tombstone deletion',
        '🎓 Cashier Mini-Tutorial: Dedicated 4-step onboarding guide for fresh staff members',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.14',
      date: 'September 2026',
      highlights: [
        '🛡️ Permanent Catalog Deletion: Tombstone sync prevents deleted products from reappearing',
        '📦 Resilient Barcode Sync: Smart column-isolated upload with automatic re-sync for existing items',
        '🎓 Cashier Mini-Tutorial: Dedicated 4-step onboarding shown exclusively on first cashier login',
        '🚀 Focused App Updates: Updates display What\'s New release notes directly without repeating tutorials',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.13',
      date: 'September 2026',
      highlights: [
        '🛡️ Delete Confirmation Stability: Fixed unmounted context null-check crash when removing products',
        '📦 Cloud Barcode Sync: Bidirectional push and pull of product barcodes to Supabase',
        '⚡ Restock Flow Polish: Immediate dialog dismissal preventing UI rebuild lag',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.12',
      date: 'September 2026',
      highlights: [
        '📷 Barcode Scanner Fix: Resolved R8/ProGuard reflection crash on release builds',
        '📊 Tiered Error Telemetry: Industry-standard Fatal, Error, Warning, and Info classification',
        '🔄 OTA Update Resilience: Split ABI version normalization across all Android device architectures',
        '🛡️ Supabase & Sentry Telemetry: Dual routing with automatic schema fallback for device warnings',
        '🖨️ Hardware Degradation Protection: Graceful warnings for camera permissions and printer status',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.11',
      date: 'September 2026',
      highlights: [
        '🔐 Store Isolation: Multi-tenant store catalogs & order history scoping',
        '📅 Specific Date Reports: Pick any past date for daily revenue, sales & exports',
        '📶 Offline Banner Refinement: Structural layout prevents top AppBar button obstruction',
        '🎨 Layout Polish: Spacious KPI cards and responsive payment legends avoid text clipping',
        '📷 Barcode Scanner Polish: Instant camera permission recovery & retry action',
        '🛡️ Supabase Crash Logger: Resilient error audit logs stored in public.app_crashes',
        '🧹 Clean Catalog: Removed sample seed products for fresh store setups',
        '🔑 Security Polish: Automatic default PIN hint hiding once PIN is changed',
        '⚡ Version Code Normalization: Clean build number display',
        '💡 Feature Tour: Comprehensive 7-step interactive walkthrough with pro tips',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.10',
      date: 'September 2026',
      highlights: [
        '🖨️ Receipt Printing: Direct thermal printer support & WhatsApp PDF sharing',
        '📊 Reports Export: One-tap CSV (Excel) and PDF sales summary sheets',
        '🔍 Barcode Scanner: Fast camera scanning on the Sell screen for instant checkout',
        '⚙️ Settings Polish: Custom tax rate (%) & payment method toggles (Cash, M-Pesa, Card)',
        '💡 App Tutorial: Interactive 4-step onboarding guide for new cashiers',
        '🛡️ Default PIN Alert: Security warning advising owners to replace PIN 1234',
        '🗑️ Safe Data Reset: Clean local data cache with PIN verification',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.9',
      date: 'September 2026',
      highlights: [
        '🔄 Cloud Order Pull: Past sales history and line items sync on owner sign-in',
        '🛡️ Sentry Telemetry: In-app health verification ping and error diagnostics',
        '📦 OTA Stability: Hardened Android FileProvider installer support',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.8',
      date: 'September 2026',
      highlights: [
        '☁️ Cloud Bucket OTA: Supabase Storage hosting for reliable in-app updates',
        '🔑 Seamless Upgrades: Unified persistent release certificate',
      ],
    ),
  ];

  /// Display notes for the current version only
  static void showCurrentReleaseNotes(BuildContext context) {
    showWhatsNewDialog(context);
  }

  /// Check if the user is launching a newly updated version
  static Future<bool> shouldShowWhatsNew() async {
    try {
      final info = await AppPackageInfo.fromPlatform();
      final currentCode = info.buildNumber;
      if (currentCode.isEmpty) return false;

      final lastSeen = await _storage.read(key: _lastSeenVersionKey);
      return lastSeen != null && lastSeen != currentCode;
    } catch (_) {
      return false;
    }
  }

  /// Mark the current version as seen
  static Future<void> markCurrentVersionSeen() async {
    try {
      final info = await AppPackageInfo.fromPlatform();
      if (info.buildNumber.isNotEmpty) {
        await _storage.write(key: _lastSeenVersionKey, value: info.buildNumber);
      }
    } catch (_) {}
  }

  /// Display "What's New" Dialog
  static void showWhatsNewDialog(BuildContext context, {VoidCallback? onDismissed}) {
    final latest = releases.first;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0F5),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Text('✨', style: TextStyle(fontSize: 32)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "What's New in GalaxyThuo POS",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      'Version ${latest.version} • ${latest.date}',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              // Highlights List
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(20),
                  itemCount: latest.highlights.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final item = latest.highlights[idx];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              height: 1.4,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Dismiss button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      markCurrentVersionSeen();
                      Navigator.of(ctx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      onDismissed != null ? 'Explore & Quick Tour 🚀' : 'Got It, Let\'s Sell! 🚀',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      markCurrentVersionSeen();
      onDismissed?.call();
    });
  }

  /// Display full release history
  static void showAllReleasesSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.history_edu_rounded, color: AppColors.primary, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    'Release Notes & Changelog',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: releases.length,
                separatorBuilder: (_, _) => const Divider(height: 32),
                itemBuilder: (context, index) {
                  final rel = releases[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'v${rel.version}',
                              style: GoogleFonts.inter(fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                          Text(rel.date, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...rel.highlights.map(
                        (h) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '• $h',
                            style: GoogleFonts.inter(fontSize: 13, height: 1.4, color: AppColors.textMedium),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
