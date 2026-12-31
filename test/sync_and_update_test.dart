import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/services/app_update_service.dart';
import 'package:galaxythuo/core/sync/sync_engine.dart';
import 'package:galaxythuo/core/sync/sync_provider.dart';

void main() {
  group('Sync Models Tests', () {
    test('SyncResult holds correct success metrics including productsPushed', () {
      const result = SyncResult(
        ordersPushed: 5,
        ordersPulled: 8,
        productsPulled: 12,
        productsPushed: 3,
        success: true,
      );
      expect(result.ordersPushed, 5);
      expect(result.ordersPulled, 8);
      expect(result.productsPulled, 12);
      expect(result.productsPushed, 3);
      expect(result.success, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('SyncState copyWith preserves or updates values correctly', () {
      const initial = SyncState(status: SyncStatus.synced);
      expect(initial.status, SyncStatus.synced);
      expect(initial.unsyncedOrdersCount, 0);

      final updated = initial.copyWith(
        status: SyncStatus.offline,
        unsyncedOrdersCount: 3,
      );
      expect(updated.status, SyncStatus.offline);
      expect(updated.unsyncedOrdersCount, 3);
    });

    test('SyncEngine pending deletions tombstone stages and removes deleted IDs', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();

      expect(await SyncEngine.getPendingDeletesFromStorage(storage), isEmpty);

      await SyncEngine.stagePendingDeleteToStorage('prod-uuid-1', storage);
      await SyncEngine.stagePendingDeleteToStorage('prod-uuid-2', storage);

      final staged = await SyncEngine.getPendingDeletesFromStorage(storage);
      expect(staged, contains('prod-uuid-1'));
      expect(staged, contains('prod-uuid-2'));
      expect(staged.length, 2);

      await SyncEngine.removePendingDeleteFromStorage('prod-uuid-1', storage);
      final remaining = await SyncEngine.getPendingDeletesFromStorage(storage);
      expect(remaining, isNot(contains('prod-uuid-1')));
      expect(remaining, contains('prod-uuid-2'));
    });
  });

  group('AppUpdateInfo Tests', () {
    test('AppUpdateInfo initializes with all fields', () {
      const update = AppUpdateInfo(
        versionName: '1.0.2',
        versionCode: 3,
        apkUrl: 'https://github.com/Geraldk42/Mautamu/releases',
        releaseNotes: '• Bug fixes and speed improvements',
        isMandatory: false,
      );

      expect(update.versionName, '1.0.2');
      expect(update.versionCode, 3);
      expect(update.apkUrl, contains('github.com'));
      expect(update.releaseNotes, isNotNull);
      expect(update.isMandatory, isFalse);
    });

    test('AppUpdateService.isNewerVersion detects updates across ABI offsets and semver', () {
      // Scenario 1: Phone running ARM64 build 11 (2011), Supabase has raw build 12
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 2011,
          remoteCode: 12,
          localName: '1.0.10',
          remoteName: '1.0.11',
        ),
        isTrue,
      );

      // Scenario 2: Phone running ARM64 build 10 (2010), Supabase has ARM64 code 2012
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 2010,
          remoteCode: 2012,
          localName: '1.0.10',
          remoteName: '1.0.11',
        ),
        isTrue,
      );

      // Scenario 3: Raw build numbers without ABI offset (12 > 11)
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 11,
          remoteCode: 12,
          localName: '1.0.10',
          remoteName: '1.0.11',
        ),
        isTrue,
      );

      // Scenario 4: Semver newer even if versionCode is identical
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 12,
          remoteCode: 12,
          localName: '1.0.10',
          remoteName: '1.0.11',
        ),
        isTrue,
      );

      // Scenario 5: Already on latest version (both 1.0.11+12 / 2012)
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 2012,
          remoteCode: 2012,
          localName: '1.0.11',
          remoteName: '1.0.11',
        ),
        isFalse,
      );

      // Scenario 6: Local build is ahead (e.g. debug build 2013 vs remote 2012)
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 2013,
          remoteCode: 2012,
          localName: '1.0.12',
          remoteName: '1.0.11',
        ),
        isFalse,
      );

      // Scenario 7: 32-bit armeabi-v7a (1006) vs 64-bit remote code (2006) on same version
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 1006,
          remoteCode: 2006,
          localName: '1.0.5',
          remoteName: '1.0.5',
        ),
        isFalse,
      );

      // Scenario 8: 32-bit armeabi-v7a (1006) vs newer 64-bit remote code (2007)
      expect(
        AppUpdateService.isNewerVersion(
          localCode: 1006,
          remoteCode: 2007,
          localName: '1.0.5',
          remoteName: '1.0.6',
        ),
        isTrue,
      );
    });
  });
}
