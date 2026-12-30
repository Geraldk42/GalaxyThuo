import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/network/network_exception_classifier.dart';
import 'core/network/supabase_config.dart';
import 'core/services/crash_logger_service.dart';
import 'core/widgets/global_error_boundary.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize CrashLoggerService (caches app version, etc.)
  await CrashLoggerService.initialize();

  // Gracefully catch rendering and unhandled asynchronous errors
  ErrorWidget.builder = GlobalErrorBoundary.errorWidgetBuilder;
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (NetworkExceptionClassifier.isNetworkException(details.exception)) {
      CrashLoggerService.recordCrash(
        details.exception,
        details.stack,
        reason: details.context?.toString() ?? details.summary.toString(),
        fatal: false,
        category: ErrorCategory.network,
      );
    } else {
      CrashLoggerService.recordFlutterError(details);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    final isNetwork = NetworkExceptionClassifier.isNetworkException(error);
    CrashLoggerService.recordCrash(
      error,
      stack,
      fatal: !isNetwork,
      category: isNetwork ? ErrorCategory.network : ErrorCategory.code,
    );
    return true; // marks error as handled, preventing unhandled crash
  };

  // Crash early with a clear message if secrets aren't loaded.
  // Run with: flutter run --dart-define-from-file=.env.json
  assertSecretsLoaded();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
    debug: false,
  );

  const app = ProviderScope(
    child: GalaxyThuoApp(),
  );

  // If SENTRY_DSN is present, boot with Sentry monitoring; otherwise boot directly.
  if (sentryDsn.isNotEmpty) {
    await SentryFlutter.init(
      (options) {
        options.dsn = sentryDsn;
        options.tracesSampleRate = 1.0;
        options.beforeSend = (event, hint) {
          final throwable = event.throwable;
          // Filter out false-alarm fatal crash events for transient network/auth retry drops
          if (NetworkExceptionClassifier.isNetworkException(throwable)) {
            if (event.level == SentryLevel.fatal) {
              return null; // Suppress false fatal crash reports for background network drops
            }
          }
          return event;
        };
      },
      appRunner: () => runApp(app),
    );
  } else {
    runApp(app);
  }
}

/// Global Supabase client — use anywhere via: supabase.from('products')
final supabase = Supabase.instance.client;
