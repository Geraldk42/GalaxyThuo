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
      version: '1.0.11',
      date: 'January 2027',
      highlights: [
        '🚀 Rebranded to DukaFlow POS: Multi-tenant SaaS architecture with customizable Business Name & Brand Color Theme synced to the Store Owner account across all devices',
        '🎨 Store Owner Onboarding Wizard: 2-step setup for Business Name, Brand Color Theme, Warehouse-only Main Store, and Retail Shops',
        '🏭 Main Store (Warehouse) & 2-Step Dispatch/Receive: Dispatch bulk stock from the Warehouse (or shops) and confirm receipt at the destination shop with full actor timestamps',
        '🖨️ Printable Industry-Standard Audit Reports & Vouchers: Print 80mm thermal vouchers, A4 PDF audit reports, or share PDFs for Stock Transfers, Dispatches, and Owner Stock Consumptions',
        '📦 Batch Stock Requests & Transfers: Queue multiple products per request or transfer in one go',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.10',
      date: 'January 2027',
      highlights: [
        '🏪 Multi-Shop Management & Order Attribution: Create and name multiple shops, inspect per-shop inventory, and see which shop every order belongs to with Store Owner cross-shop filtering',
        '🔄 Inter-Shop Stock Transfers & Partial Fulfillment: Cashiers can request stock from another shop, and Store Owners can review, edit/partially fulfill, or transfer stock directly with a complete audit log',
        '👥 Strict Cashier Shop Assignment & Staff Editing: Cashiers can only log in to their assigned shop; Store Owners can edit staff details, reassign cashiers to another shop, and toggle PIN visibility',
        '🏷️ Custom Product Categories: Create new product categories with custom names and icons right when adding or editing products',
        '🔒 Owner Stock Consumption Audit: Log personal/staff stock consumption from the catalog, verified via device Biometrics (with Owner PIN fallback) and recorded in an immutable audit trail',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.9',
      date: 'December 2026',
      highlights: [
        '📱 M-Pesa STK Push on Tab Settlement: Prompt customers for their PIN or confirm manual Till/Paybill payments when settling open tabs',
        '👥 Cross-Device Staff Sync: Cashiers & Store Owners created on one device now sync securely across all devices under the same Store Owner account',
        '🧾 Dedicated Open Tabs Screen: New Tabs menu to open, add items to, print unpaid customer bills, and settle table/guest tabs',
        '🔒 Owner-PIN Order Voiding: Void orders with Store Owner PIN verification and automatic stock restoration',
        '👤 Cashier Order Scoping: Cashiers see only their own tabs and orders; Store Owners see all staff sales and shift summaries',
        '🖨️ Served By on Bills & Receipts: Shows which cashier or owner served the order with clean, emoji-free printouts',
        '🔄 32-Bit & 64-Bit OTA Fix: Normalized ABI version checks so 32-bit devices no longer loop update prompts',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.5',
      date: 'December 2026',
      highlights: [
        '📱 Split 32-bit & 64-bit Builds: Added dedicated 32-bit ARM support alongside 64-bit for wider Android compatibility',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.3',
      date: 'December 2026',
      highlights: [
        '💳 M-Pesa Daraja STK Push: Initiate Lipa Na M-Pesa prompts (Paybill & Till) directly from Checkout with live confirmation',
        '🌙 Subtle Dark Mode: Refined zinc-charcoal palette across all screens, dialogs, and text inputs',
        '👁️ Cloud Login Polish: Added show/hide password toggle and theme-aware inputs',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.2',
      date: 'December 2026',
      highlights: [
        '📋 Grid & Excel-Style List View: Toggle between product cards and a compact table view on the Sell screen',
        '👆 Tap-Anywhere Add to Cart: Tap any product card or row to add items immediately with haptic feedback',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.1',
      date: 'December 2026',
      highlights: [
        '🛡️ Offline Login Resilience: Clear, calm offline messages when signing in without internet',
      ],
    ),
    ReleaseNoteEntry(
      version: '1.0.0',
      date: 'December 2026',
      highlights: [
        '🥂 GalaxyThuo POS Launch: Bar & restaurant catalog categories, Warm Amber & Charcoal theme, Light/Dark mode, and offline-first sync',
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
                      "What's New in DukaFlow POS",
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
                        Icon(Icons.check_circle_rounded, size: 18, color: AppColors.primary),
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
                  Icon(Icons.history_edu_rounded, color: AppColors.primary, size: 24),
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
