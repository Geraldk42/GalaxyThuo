import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/services/crash_logger_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CrashLoggerService Tests', () {
    test('CrashLoggerService.initialize initializes safely', () async {
      await expectLater(CrashLoggerService.initialize(), completes);
    });

    test('recordCrash handles unhandled exceptions safely without throwing', () {
      expect(
        () => CrashLoggerService.recordCrash(
          Exception('Simulated unhandled exception for POS verification'),
          StackTrace.current,
          reason: 'Unit test verification',
          fatal: false,
          category: ErrorCategory.code,
        ),
        returnsNormally,
      );
    });

    test('recordFlutterError handles FlutterErrorDetails safely without throwing', () {
      final details = FlutterErrorDetails(
        exception: StateError('Simulated UI build failure'),
        stack: StackTrace.current,
        library: 'mautamu_test',
        context: ErrorDescription('while building Widget test'),
      );

      expect(
        () => CrashLoggerService.recordFlutterError(details),
        returnsNormally,
      );
    });

    test('logError dispatches non-fatal errors safely with metadata', () {
      expect(
        () => CrashLoggerService.logError(
          'ML Kit detector instantiation failed',
          stackTrace: StackTrace.current,
          category: ErrorCategory.device,
          reason: 'Barcode scanner camera init failure',
          context: {'screen': 'barcode_scanner_modal', 'cameraFacing': 'back'},
        ),
        returnsNormally,
      );
    });

    test('logWarning records environmental/device bottlenecks without throwing', () {
      expect(
        () => CrashLoggerService.logWarning(
          'Camera permission denied by user',
          category: ErrorCategory.permission,
          context: {'screen': 'barcode_scanner_modal'},
        ),
        returnsNormally,
      );

      expect(
        () => CrashLoggerService.logWarning(
          'Thermal printer disconnected or unavailable',
          category: ErrorCategory.device,
          context: {'orderNumber': 'ORD-1001'},
        ),
        returnsNormally,
      );

      expect(
        () => CrashLoggerService.logWarning(
          'SyncEngine network timeout',
          category: ErrorCategory.network,
          context: {'action': 'syncAll'},
        ),
        returnsNormally,
      );
    });

    test('logInfo dispatches diagnostic breadcrumbs safely', () {
      expect(
        () => CrashLoggerService.logInfo(
          'Staff operator changed PIN successfully',
          category: ErrorCategory.auth,
          context: {'role': 'owner'},
        ),
        returnsNormally,
      );
    });

    test('ErrorSeverity and ErrorCategory enums have expected values', () {
      expect(ErrorSeverity.values.map((e) => e.name), containsAll(['fatal', 'error', 'warning', 'info']));
      expect(ErrorCategory.values.map((e) => e.name), containsAll(['code', 'device', 'permission', 'network', 'auth']));
    });
  });
}
