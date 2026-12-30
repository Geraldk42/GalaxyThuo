import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';

class TutorialSheet extends StatefulWidget {
  final List<TutorialStep>? customSteps;
  final String? customStorageKey;
  final VoidCallback? onCompleted;

  const TutorialSheet({
    super.key,
    this.customSteps,
    this.customStorageKey,
    this.onCompleted,
  });

  static const String storageKey = 'has_seen_pos_tutorial';

  /// Check if user has already completed or skipped the main tutorial
  static Future<bool> shouldShowTutorial() async {
    try {
      const storage = FlutterSecureStorage();
      final seen = await storage.read(key: storageKey);
      return seen != 'true';
    } catch (_) {
      return false;
    }
  }

  /// Mark main tutorial as seen
  static Future<void> markTutorialSeen() async {
    try {
      const storage = FlutterSecureStorage();
      await storage.write(key: storageKey, value: 'true');
    } catch (_) {}
  }

  /// Storage key for cashier mini tutorial per staffId
  static String cashierStorageKey(String staffId) => 'has_seen_cashier_tutorial_$staffId';

  /// Check if a specific cashier has already completed or skipped their mini tutorial
  static Future<bool> shouldShowCashierTutorial(String staffId) async {
    try {
      const storage = FlutterSecureStorage();
      final seen = await storage.read(key: cashierStorageKey(staffId));
      return seen != 'true';
    } catch (_) {
      return false;
    }
  }

  /// Mark cashier mini tutorial as seen for a specific staffId
  static Future<void> markCashierTutorialSeen(String staffId) async {
    try {
      const storage = FlutterSecureStorage();
      await storage.write(key: cashierStorageKey(staffId), value: 'true');
    } catch (_) {}
  }

  /// Reset tutorial so it can be re-viewed
  static Future<void> resetTutorial() async {
    try {
      const storage = FlutterSecureStorage();
      await storage.delete(key: storageKey);
    } catch (_) {}
  }

  /// Focused 4-step mini tutorial specifically for cashiers on first login
  static const List<TutorialStep> cashierSteps = [
    TutorialStep(
      emoji: '👋',
      badge: 'Welcome Cashier',
      title: 'Welcome to Mautamu POS!',
      subtitle: 'Your fast and easy station for serving customers, ringing up sweet treats, and completing sales without hassle.',
      highlights: [
        'Ring up items quickly by tapping or searching product names',
        'Use the top category chips (Candy, Ice Cream, Cake, Soft Drinks) for quick filtering',
        'Works seamlessly offline — continue selling even if internet drops',
      ],
      proTip: 'Need to switch operators or step away? Tap your name badge at the top right to switch or lock the terminal.',
    ),
    TutorialStep(
      emoji: '🔍',
      badge: 'Barcode & Cart',
      title: 'Fast Barcode Scanning & Cart Controls',
      subtitle: 'Scan product barcodes with your camera for lightning-fast checkout without searching.',
      highlights: [
        'Tap the Barcode Scanner icon in the search bar to scan packaging instantly',
        'Adjust quantities using the (+) and (-) buttons in the cart panel',
        'Swipe or tap the trash icon to remove an item, or tap "Clear" to reset the cart',
      ],
      proTip: 'If a barcode cannot be read by camera, simply search the first few letters of the item name in the search bar.',
    ),
    TutorialStep(
      emoji: '💳',
      badge: 'Tender & Change',
      title: 'Collecting Payment & Change Calculation',
      subtitle: 'Take payment with Cash, M-Pesa, or Card with automatic change calculations.',
      highlights: [
        'Select Cash, M-Pesa, or Card during checkout',
        'For cash, type the amount received to see exact change due immediately',
        'Tap "Complete Sale" to finalize the transaction and update store stock',
      ],
      proTip: 'Always double-check cash tender with the customer before handing over change.',
    ),
    TutorialStep(
      emoji: '🧾',
      badge: 'Receipts & Orders',
      title: 'Thermal Receipts & Shift Orders',
      subtitle: 'Print physical receipts on 58mm/80mm thermal printers or share digital invoices on WhatsApp.',
      highlights: [
        'Tap "Print Receipt" right after checkout for an instant customer copy',
        'Share digital receipts directly to a customer’s phone via WhatsApp or SMS',
        'Check the "Orders" tab at the bottom to view your past transactions or reprint tickets',
      ],
      proTip: 'All sales you complete are attributed to your cashier name for easy shift reconciliation.',
    ),
  ];

  /// All comprehensive onboarding tutorial steps (Owner / Fresh Install)
  static const List<TutorialStep> steps = [
    TutorialStep(
      emoji: '🍬',
      badge: 'Getting Started',
      title: 'Fast Sweet Shop POS',
      subtitle: 'Engineered for candy counters, bakeries, ice cream parlors & drink shops. Designed to run offline-first with zero checkout lag.',
      highlights: [
        'Lightning-fast item selection and live ticket calculations',
        'Works 100% offline — sales never stop when internet drops',
        'Operator switcher for smooth cashier and owner shift handovers',
      ],
      proTip: 'Tap the operator badge at the top right anytime to switch between Cashier and Owner modes.',
    ),
    TutorialStep(
      emoji: '🛒',
      badge: 'Selling & Scanner',
      title: 'Quick Selling & Barcode Scanner',
      subtitle: 'Browse products by category or use your camera to scan barcodes directly into the customer cart.',
      highlights: [
        'Camera barcode scanner for instant package lookup',
        'Real-time inventory levels prevent selling depleted items',
        'Quick quantity +/- controls and one-tap ticket clearing',
      ],
      proTip: 'Tap the barcode scanner icon inside the search bar to scan packaging with your device camera.',
    ),
    TutorialStep(
      emoji: '🧾',
      badge: 'Checkout & Receipts',
      title: 'Multi-Payments & Modern Receipts',
      subtitle: 'Ring up sales via Cash, M-Pesa, or Card. Print thermal receipts or share digital invoices directly on WhatsApp.',
      highlights: [
        'Accept Cash, M-Pesa & Card with instant change calculator',
        'Print to 58mm/80mm thermal printers via Android PrintManager',
        'Share formatted text receipts and PDF invoices on WhatsApp or SMS',
      ],
      proTip: 'Every completed sale is saved in the Orders tab where you can reprint or re-share receipts at any time.',
    ),
    TutorialStep(
      emoji: '📊',
      badge: 'Reports & Analytics',
      title: 'Sales Analytics & Date Filtering',
      subtitle: 'Track gross revenue, average order value, payment distribution, and best-selling products in real time.',
      highlights: [
        'Filter by Today, Week, Month, All Time, or any Specific Date',
        'Visual category revenue charts and payment method splits',
        'One-tap export to CSV (Excel) or printable executive PDF',
      ],
      proTip: 'Use the Specific Date filter to reconcile your physical till cash with system sales at the end of each shift.',
    ),
    TutorialStep(
      emoji: '🔐',
      badge: 'Staff & Security',
      title: 'Role Permissions & 4-Digit PIN',
      subtitle: 'Keep your business numbers secure while empowering staff cashiers to ring up orders smoothly.',
      highlights: [
        'Cashiers can sell and view orders; Reports & Settings are locked',
        'Salted 4-digit PIN authentication for switching operators',
        'Dynamic security alerts until default Owner PIN (1234) is updated',
      ],
      proTip: 'Change your PIN in Settings to lock your financial reports from unauthorized eyes.',
    ),
    TutorialStep(
      emoji: '☁️',
      badge: 'Cloud Backup & Sync',
      title: 'Automatic Cloud Sync & Isolation',
      subtitle: 'Every sale is saved instantly to local SQLite storage and automatically synced to Supabase when connected.',
      highlights: [
        'Automatic background sync with live status indicator',
        'Multi-tenant store isolation protects your catalog & sales data',
        'Instant catalog and past order recovery on new device sign-in',
      ],
      proTip: 'The cloud indicator in the top bar turns green when your local records are 100% synced with the cloud.',
    ),
    TutorialStep(
      emoji: '⚙️',
      badge: 'Customization & Updates',
      title: 'Tax, OTA Updates & Replay',
      subtitle: 'Tailor your store setup, configure custom VAT rates, and keep your POS app up to date with new features.',
      highlights: [
        'Configurable VAT rate (default 16%) or tax-exempt selling',
        'In-app Over-The-Air (OTA) APK updates with release notes',
        'Replay this tutorial or clear local cache anytime in Settings',
      ],
      proTip: 'You can re-launch this entire tutorial anytime from Settings > App & Help > View App Tutorial.',
    ),
  ];

  @override
  State<TutorialSheet> createState() => _TutorialSheetState();
}

class _TutorialSheetState extends State<TutorialSheet> {
  final _pageController = PageController();
  int _currentPage = 0;

  List<TutorialStep> get _steps => widget.customSteps ?? TutorialSheet.steps;

  void _finish() async {
    if (widget.customStorageKey != null) {
      try {
        const storage = FlutterSecureStorage();
        await storage.write(key: widget.customStorageKey!, value: 'true');
      } catch (_) {}
    } else {
      await TutorialSheet.markTutorialSeen();
    }
    if (mounted) {
      widget.onCompleted?.call();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 600),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top Bar with Step Badge & Skip Button
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryLight.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      'Step ${_currentPage + 1} of ${_steps.length} • ${_steps[_currentPage].badge}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: Text(
                      'Skip',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Carousel Content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _steps.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final step = _steps[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Animated Hero Emoji Badge
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFF0F5), Color(0xFFFFE4E1)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 2),
                          ),
                          alignment: Alignment.center,
                          child: Text(step.emoji, style: const TextStyle(fontSize: 36)),
                        ),
                        const SizedBox(height: 12),

                        // Title
                        Text(
                          step.title,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Subtitle
                        Text(
                          step.subtitle,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.textMedium,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Highlights List Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: step.highlights.map((h) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primary),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        h,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textDark,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Pro Tip Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF9E6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFFE082)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💡', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: const Color(0xFF6D4C41),
                                      height: 1.35,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'Pro Tip: ',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      TextSpan(text: step.proTip),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation & Progress Dots
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Column(
                children: [
                  // Tappable Dots Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _steps.length,
                      (index) => InkWell(
                        onTap: () => _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        ),
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: _currentPage == index ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _currentPage == index ? AppColors.primary : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Navigation Action Buttons
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () {
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textDark,
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: Text(
                                '← Back',
                                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () {
                              if (_currentPage < _steps.length - 1) {
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              } else {
                                _finish();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(
                              _currentPage == _steps.length - 1 ? 'Get Started 🚀' : 'Next Step →',
                              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TutorialStep {
  final String emoji;
  final String badge;
  final String title;
  final String subtitle;
  final List<String> highlights;
  final String proTip;

  const TutorialStep({
    required this.emoji,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.proTip,
  });
}
