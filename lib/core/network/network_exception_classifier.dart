import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthRetryableFetchException;

/// Centralized utility to detect transient network and transport disruptions
/// and produce dignified, calm messages complying with the GK42 Design System.
class NetworkExceptionClassifier {
  NetworkExceptionClassifier._();

  /// Known keywords and error codes indicating transport/network layer failures.
  static const _networkKeywords = <String>[
    'handshake',
    'socket',
    'connection reset',
    'connection terminated',
    'connection closed',
    'connection refused',
    'connection timed out',
    'timed out',
    'timeout',
    'broken pipe',
    'failed host lookup',
    'network is unreachable',
    'no address associated with hostname',
    'authretryablefetchexception',
    'clientexception',
    'errno = 104', // ECONNRESET
    'errno = 111', // ECONNREFUSED
    'errno = 110', // ETIMEDOUT
    'errno = 113', // EHOSTUNREACH
    'errno = 101', // ENETUNREACH
    'errno = 32',  // EPIPE
    'offline',
  ];

  /// Evaluates whether an error object or exception represents a transient network
  /// issue, connection reset, or SSL/TLS handshake termination.
  static bool isNetworkException(dynamic error) {
    if (error == null) return false;

    // Direct type checks
    if (error is SocketException ||
        error is HandshakeException ||
        error is TlsException ||
        error is CertificateException ||
        error is HttpException ||
        error is AuthRetryableFetchException) {
      return true;
    }

    final typeName = error.runtimeType.toString();
    if (typeName == 'ClientException') {
      return true;
    }

    // Inspect string representation for nested or wrapped platform errors
    final errStr = error.toString().toLowerCase();
    for (final keyword in _networkKeywords) {
      if (errStr.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  /// Dignified 4-part message adhering to GK42 Section 5:
  /// 1. Calm Diagnosis: State what occurred in human terms.
  /// 2. Contextual Cause: Explain without technical jargon.
  /// 3. Data Guarantee: Reassure that local data is safe.
  /// 4. Recovery Action: State clear next step.
  static String getCalmUserMessage([dynamic error]) {
    return 'Connection paused momentarily. The internet signal was interrupted, but all your sales, orders, and products are safely preserved on this device. Sync will resume automatically once connected.';
  }

  /// Compact message suitable for Tier 2 Non-Blocking Ambient Banners/SnackBars.
  static String getCalmShortMessage([dynamic error]) {
    return 'Working offline — all records saved locally.';
  }
}
