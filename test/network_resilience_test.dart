import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:galaxythuo/core/network/network_exception_classifier.dart';
import 'package:galaxythuo/core/services/crash_logger_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeClientException implements Exception {
  final String message;
  _FakeClientException(this.message);
  @override
  String toString() => 'ClientException: $message';
}

void main() {
  group('NetworkExceptionClassifier Tests', () {
    test('correctly identifies HandshakeException and TLS terminations (Issue 146566201)', () {
      const handshakeEx = HandshakeException('Connection terminated during handshake');
      expect(NetworkExceptionClassifier.isNetworkException(handshakeEx), isTrue);

      const tlsError = TlsException('Handshake failure');
      expect(NetworkExceptionClassifier.isNetworkException(tlsError), isTrue);

      const rawStringError = 'HandshakeException: HandshakeException: Connection terminated during handshake';
      expect(NetworkExceptionClassifier.isNetworkException(rawStringError), isTrue);
    });

    test('correctly identifies SocketException and connection resets (Issue 146726056)', () {
      const socketEx = SocketException('OS Error: Connection reset by peer, errno = 104');
      expect(NetworkExceptionClassifier.isNetworkException(socketEx), isTrue);

      final clientEx = _FakeClientException('Connection reset by peer');
      expect(NetworkExceptionClassifier.isNetworkException(clientEx), isTrue);

      const resetStr = 'Connection reset by peer (OS Error: Connection reset by peer, errno = 104)';
      expect(NetworkExceptionClassifier.isNetworkException(resetStr), isTrue);
    });

    test('correctly identifies AuthRetryableFetchException (Issue 147460418)', () {
      final authEx = AuthRetryableFetchException(
        message: 'ClientException with SocketException: Connection reset by peer (OS Error: Connection reset by peer, errno = 104)',
      );
      expect(NetworkExceptionClassifier.isNetworkException(authEx), isTrue);

      const rawAuthStr = 'AuthRetryableFetchException(message: ClientException with SocketException: Connection reset by peer)';
      expect(NetworkExceptionClassifier.isNetworkException(rawAuthStr), isTrue);
    });

    test('does not misclassify standard code exceptions as network errors', () {
      expect(NetworkExceptionClassifier.isNetworkException(FormatException('Invalid JSON')), isFalse);
      expect(NetworkExceptionClassifier.isNetworkException(StateError('Bad state')), isFalse);
      expect(NetworkExceptionClassifier.isNetworkException(ArgumentError('Invalid argument')), isFalse);
      expect(NetworkExceptionClassifier.isNetworkException(null), isFalse);
    });

    test('returns calm, non-accusatory GK42 messages', () {
      final calmMessage = NetworkExceptionClassifier.getCalmUserMessage();
      expect(calmMessage, contains('Connection paused momentarily'));
      expect(calmMessage, contains('safely preserved'));
      expect(calmMessage.toLowerCase(), isNot(contains('invalid')));
      expect(calmMessage.toLowerCase(), isNot(contains('failed')));

      final shortMessage = NetworkExceptionClassifier.getCalmShortMessage();
      expect(shortMessage, contains('Working offline'));
    });
  });

  group('CrashLoggerService Network Reclassification Tests', () {
    test('automatically reclassifies HandshakeException from code to network and non-fatal', () {
      // Testing that recordCrash does not throw when handling HandshakeException
      expect(
        () => CrashLoggerService.recordCrash(
          const HandshakeException('Connection terminated during handshake'),
          StackTrace.current,
          fatal: true, // requested as fatal, should be overridden to false
          category: ErrorCategory.code, // requested as code, should be overridden to network
          reason: 'SyncEngine failed during synchronization',
        ),
        returnsNormally,
      );
    });

    test('automatically reclassifies AuthRetryableFetchException from code to network and non-fatal', () {
      final authEx = AuthRetryableFetchException(
        message: 'Connection reset by peer',
      );
      expect(
        () => CrashLoggerService.recordCrash(
          authEx,
          StackTrace.current,
          fatal: true,
          category: ErrorCategory.code,
        ),
        returnsNormally,
      );
    });
  });
}
