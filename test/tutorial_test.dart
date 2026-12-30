import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/features/onboarding/presentation/tutorial_sheet.dart';
import 'package:galaxythuo/core/services/release_notes_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:galaxythuo/core/services/app_package_info.dart';

void main() {
  group('Comprehensive Tutorial & Onboarding Tests', () {
    setUp(() {
      AppPackageInfo.mockPlatformInfo = const AppPackageInfo(version: '1.1.0', buildNumber: '15');
    });

    tearDown(() {
      AppPackageInfo.mockPlatformInfo = null;
    });
    test('TutorialSheet contains 7 comprehensive guided steps for fresh install', () {
      expect(TutorialSheet.steps.length, 7);
    });

    test('Cashier mini-tutorial contains 4 focused steps for cashier onboarding', () {
      expect(TutorialSheet.cashierSteps.length, 4);
      for (int i = 0; i < TutorialSheet.cashierSteps.length; i++) {
        final step = TutorialSheet.cashierSteps[i];
        expect(step.emoji, isNotEmpty);
        expect(step.badge, isNotEmpty);
        expect(step.title, isNotEmpty);
        expect(step.subtitle, isNotEmpty);
        expect(step.highlights.length, greaterThanOrEqualTo(2));
        expect(step.proTip, isNotEmpty);
      }
    });

    test('Each tutorial step has complete content, highlights, and pro tips', () {
      for (int i = 0; i < TutorialSheet.steps.length; i++) {
        final step = TutorialSheet.steps[i];
        expect(step.emoji, isNotEmpty, reason: 'Step $i missing emoji');
        expect(step.badge, isNotEmpty, reason: 'Step $i missing badge');
        expect(step.title, isNotEmpty, reason: 'Step $i missing title');
        expect(step.subtitle, isNotEmpty, reason: 'Step $i missing subtitle');
        expect(step.highlights.length, greaterThanOrEqualTo(2),
            reason: 'Step $i should have at least 2 highlights');
        expect(step.proTip, isNotEmpty, reason: 'Step $i missing proTip');
      }
    });

    test('Cashier tutorial lifecycle tracks seen state per staffId', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const staff1 = 'staff-cashier-1';
      const staff2 = 'staff-cashier-2';

      // New cashier 1 should see tutorial
      expect(await TutorialSheet.shouldShowCashierTutorial(staff1), isTrue);
      // Mark cashier 1 as seen
      await TutorialSheet.markCashierTutorialSeen(staff1);
      expect(await TutorialSheet.shouldShowCashierTutorial(staff1), isFalse);

      // Cashier 2 is still new and should see tutorial
      expect(await TutorialSheet.shouldShowCashierTutorial(staff2), isTrue);
    });

    test('Tutorial covers all core features of GalaxyThuo POS', () {
      final badges = TutorialSheet.steps.map((s) => s.badge).toList();
      expect(badges, contains('Getting Started'));
      expect(badges, contains('Selling & Scanner'));
      expect(badges, contains('Checkout & Receipts'));
      expect(badges, contains('Reports & Analytics'));
      expect(badges, contains('Staff & Security'));
      expect(badges, contains('Cloud Backup & Sync'));
      expect(badges, contains('Customization & Updates'));

      // Check specific feature mentions
      final allHighlights = TutorialSheet.steps
          .expand((s) => s.highlights)
          .map((h) => h.toLowerCase())
          .join(' ');

      expect(allHighlights, contains('offline'));
      expect(allHighlights, contains('barcode'));
      expect(allHighlights, contains('whatsapp'));
      expect(allHighlights, contains('thermal'));
      expect(allHighlights, contains('specific date'));
      expect(allHighlights, contains('pin'));
      expect(allHighlights, contains('sync'));
      expect(allHighlights, contains('vat'));
    });

    test('ReleaseNotesService only triggers update flow for existing users who upgraded', () async {
      FlutterSecureStorage.setMockInitialValues({});
      // Fresh install: no last_seen key
      final shouldShowFresh = await ReleaseNotesService.shouldShowWhatsNew();
      expect(shouldShowFresh, isFalse);

      // Existing user from v1.0.10: last_seen is 10
      FlutterSecureStorage.setMockInitialValues({
        'last_seen_app_version_code': '10',
      });
      final shouldShowUpgrade = await ReleaseNotesService.shouldShowWhatsNew();
      expect(shouldShowUpgrade, isTrue);

      // Once marked seen: last_seen matches current build
      await ReleaseNotesService.markCurrentVersionSeen();
      final shouldShowAfterSeen = await ReleaseNotesService.shouldShowWhatsNew();
      expect(shouldShowAfterSeen, isFalse);
    });
  });
}
