import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/network_exception_classifier.dart';
import 'app_package_info.dart';

/// Severity tiers for error logging and triage in Mautamu POS.
enum ErrorSeverity {
  /// P0: Uncaught crash or unrecoverable error (e.g. unhandled exception terminating a thread).
  fatal,

  /// P1: Non-fatal error where a feature or action failed (e.g. ML Kit detector failed).
  error,

  /// P2: Expected degradation or environmental/device bottleneck (e.g. camera permission denied, printer offline).
  warning,

  /// P3: Informational milestone or diagnostic breadcrumb.
  info,
}

/// Categorization of error origin for distinguishing code defects vs device issues.
enum ErrorCategory {
  /// Code defect (null pointers, bad parsing, unhandled exceptions).
  code,

  /// Device hardware failure (camera unavailable, printer disconnected, storage full).
  device,

  /// System permission denied (camera permission, storage permission).
  permission,

  /// Network or cloud service failure (offline, timeout, Supabase 5xx).
  network,

  /// Authentication or authorization failure (session expired, invalid PIN).
  auth,
}

/// Unified tiered error and crash logging service for GalaxyThuo POS.
///
/// Dispatches errors, warnings, UI rendering failures, and platform errors
/// simultaneously to:
/// 1. Supabase `app_crashes` table (custom POS audit & SQL queryable with severity/category tiers)
/// 2. Sentry (real-time error tracking, alerts, breadcrumbs, and symbolication)
///
/// Designed with POS resilience:
/// - Fire-and-forget: Never blocks the UI or main thread.
/// - Offline safe: Gracefully handles lack of internet connectivity without rethrowing.
/// - Graceful Schema Fallback: Automatically falls back to formatted error strings if
///   Supabase table has not yet run column migrations.
class CrashLoggerService {
  CrashLoggerService._();

  static String _appVersion = '';
  static bool _initialized = false;

  /// Cached or dynamically retrieved app version string.
  static String get appVersion => _appVersion.isNotEmpty ? _appVersion : 'unknown';

  /// Initialize and cache application version information directly from platform metadata.
  static Future<void> initialize() async {
    if (_initialized && _appVersion.isNotEmpty) return;
    _initialized = true;

    try {
      final info = await AppPackageInfo.fromPlatform();
      if (info.version != 'Unknown' && info.version.isNotEmpty) {
        _appVersion = info.buildNumber.isNotEmpty
            ? '${info.version}+${info.buildNumber}'
            : info.version;
      }
    } catch (_) {
      // Fall back
    }
  }

  /// Record an unhandled error or exception (P0: Fatal or P1: High-impact error).
  static void recordCrash(
    dynamic error,
    dynamic stackTrace, {
    String? reason,
    bool fatal = false,
    ErrorCategory category = ErrorCategory.code,
    Map<String, dynamic>? context,
  }) {
    // If category is code but the exception is a network or SSL handshake disruption,
    // automatically reclassify as network and ensure it is not treated as a fatal code bug.
    final effectiveCategory = (category == ErrorCategory.code &&
            NetworkExceptionClassifier.isNetworkException(error))
        ? ErrorCategory.network
        : category;
    final effectiveFatal = fatal && effectiveCategory != ErrorCategory.network;
    final severity = effectiveFatal ? ErrorSeverity.fatal : ErrorSeverity.error;

    debugPrint('[CrashLogger] [${severity.name.toUpperCase()} | ${effectiveCategory.name.toUpperCase()}] $error');
    if (reason != null) {
      debugPrint('[CrashLogger] Reason: $reason');
    }

    unawaited(_dispatchReports(
      error: error,
      stackTrace: stackTrace,
      reason: reason,
      severity: severity,
      category: effectiveCategory,
      context: context,
    ));
  }

  /// Log a non-fatal feature failure (P1: Error).
  static void logError(
    dynamic error, {
    dynamic stackTrace,
    String? reason,
    ErrorCategory category = ErrorCategory.code,
    Map<String, dynamic>? context,
  }) {
    recordCrash(
      error,
      stackTrace,
      reason: reason,
      fatal: false,
      category: category,
      context: context,
    );
  }

  /// Log an environmental or device-specific degradation (P2: Warning).
  ///
  /// Use for expected device failures that are NOT code bugs:
  /// - User denied camera permission
  /// - Bluetooth thermal printer out of range
  /// - Network connection interrupted during sync
  static void logWarning(
    String message, {
    ErrorCategory category = ErrorCategory.device,
    String? reason,
    Map<String, dynamic>? context,
  }) {
    debugPrint('[CrashLogger] [WARN | ${category.name.toUpperCase()}] $message');
    if (reason != null) {
      debugPrint('[CrashLogger] Reason: $reason');
    }

    unawaited(_dispatchReports(
      error: message,
      stackTrace: null,
      reason: reason,
      severity: ErrorSeverity.warning,
      category: category,
      context: context,
    ));
  }

  /// Log a diagnostic milestone or audit breadcrumb (P3: Info).
  static void logInfo(
    String message, {
    ErrorCategory category = ErrorCategory.code,
    Map<String, dynamic>? context,
  }) {
    debugPrint('[CrashLogger] [INFO | ${category.name.toUpperCase()}] $message');

    unawaited(_dispatchReports(
      error: message,
      stackTrace: null,
      severity: ErrorSeverity.info,
      category: category,
      context: context,
    ));
  }

  /// Handle Flutter framework errors (e.g. build/render failures).
  static void recordFlutterError(FlutterErrorDetails details) {
    recordCrash(
      details.exception,
      details.stack,
      reason: details.context?.toString() ?? details.summary.toString(),
      fatal: false,
      category: ErrorCategory.code,
    );
  }

  static Future<void> _dispatchReports({
    required dynamic error,
    required dynamic stackTrace,
    String? reason,
    required ErrorSeverity severity,
    required ErrorCategory category,
    Map<String, dynamic>? context,
  }) async {
    final futures = <Future<void>>[];

    final isNetwork = category == ErrorCategory.network ||
        NetworkExceptionClassifier.isNetworkException(error);

    // 1. Log to Supabase app_crashes table ONLY if not a network disconnection error.
    // If the network is down or socket reset, attempting to send an HTTP insert
    // to Supabase is guaranteed to fail and log noisy secondary exceptions.
    if (!isNetwork) {
      futures.add(_logToSupabase(
        error: error,
        stackTrace: stackTrace,
        reason: reason,
        severity: severity,
        category: category,
        context: context,
      ));
    }

    // 2. Log to Sentry
    futures.add(_logToSentry(
      error: error,
      stackTrace: stackTrace,
      reason: reason,
      severity: severity,
      category: category,
      context: context,
    ));

    await Future.wait(futures);
  }

  static Future<void> _logToSupabase({
    required dynamic error,
    required dynamic stackTrace,
    String? reason,
    required ErrorSeverity severity,
    required ErrorCategory category,
    Map<String, dynamic>? context,
  }) async {
    try {
      final client = Supabase.instance.client;

      final contextPrefix = '[${defaultTargetPlatform.name} | ${severity.name.toUpperCase()} | ${category.name.toUpperCase()}${reason != null ? ' | $reason' : ''}] ';
      final fullErrorMessage = '$contextPrefix$error';

      // 1. Attempt structured insert with severity/category/context columns
      final structuredPayload = <String, dynamic>{
        'error_message': fullErrorMessage,
        'stack_trace': stackTrace?.toString(),
        'app_version': _appVersion,
        'severity': severity.name,
        'category': category.name,
        'context': context ?? <String, dynamic>{},
      };

      try {
        await client.from('app_crashes').insert(structuredPayload);
        debugPrint('[CrashLogger] Reported [${severity.name}/${category.name}] to Supabase (structured)');
        return;
      } catch (insertError) {
        // Fallback for schemas where severity/category/context columns are not yet created
        final fallbackPayload = <String, dynamic>{
          'error_message': fullErrorMessage,
          'stack_trace': stackTrace?.toString(),
          'app_version': _appVersion,
        };
        await client.from('app_crashes').insert(fallbackPayload);
        debugPrint('[CrashLogger] Reported [${severity.name}/${category.name}] to Supabase (fallback format)');
      }
    } catch (e) {
      // Offline POS resilience: Never crash if network or Supabase is unavailable
      debugPrint('[CrashLogger] Supabase logging skipped/failed: $e');
    }
  }

  static Future<void> _logToSentry({
    required dynamic error,
    required dynamic stackTrace,
    String? reason,
    required ErrorSeverity severity,
    required ErrorCategory category,
    Map<String, dynamic>? context,
  }) async {
    try {
      if (!Sentry.isEnabled) return;

      final sentryLevel = switch (severity) {
        ErrorSeverity.fatal => SentryLevel.fatal,
        ErrorSeverity.error => SentryLevel.error,
        ErrorSeverity.warning => SentryLevel.warning,
        ErrorSeverity.info => SentryLevel.info,
      };

      final isNetwork = category == ErrorCategory.network ||
          NetworkExceptionClassifier.isNetworkException(error);

      if (severity == ErrorSeverity.info || (isNetwork && severity != ErrorSeverity.fatal)) {
        // Record network degradations as breadcrumbs instead of full Sentry issues
        // so normal cellular reconnects and handshake aborts do not spam alerts.
        await Sentry.addBreadcrumb(
          Breadcrumb(
            message: error.toString(),
            category: category.name,
            level: sentryLevel,
            data: context,
            timestamp: DateTime.now().toUtc(),
          ),
        );
      } else if (severity == ErrorSeverity.warning) {
        await Sentry.captureMessage(
          error.toString(),
          level: sentryLevel,
          withScope: (scope) {
            scope.setTag('severity', severity.name);
            scope.setTag('category', category.name);
            scope.setTag('app_version', _appVersion);
            scope.setTag('platform', defaultTargetPlatform.name);
            if (reason != null) scope.setTag('reason', reason);
            if (context != null) scope.setContexts('telemetry', context);
          },
        );
      } else {
        await Sentry.captureException(
          error,
          stackTrace: stackTrace,
          withScope: (scope) {
            scope.level = sentryLevel;
            scope.setTag('severity', severity.name);
            scope.setTag('category', category.name);
            scope.setTag('fatal', (severity == ErrorSeverity.fatal).toString());
            scope.setTag('app_version', _appVersion);
            scope.setTag('platform', defaultTargetPlatform.name);
            if (reason != null) scope.setTag('reason', reason);
            if (context != null) scope.setContexts('telemetry', context);
          },
        );
      }
      debugPrint('[CrashLogger] Successfully reported [${severity.name}] to Sentry');
    } catch (e) {
      debugPrint('[CrashLogger] Sentry logging skipped/failed: $e');
    }
  }
}
