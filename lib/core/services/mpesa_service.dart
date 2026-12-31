import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../network/network_exception_classifier.dart';

enum MpesaStkStatus {
  paid,
  cancelled,
  timeout,
  failed,
}

class MpesaStkResult {
  final MpesaStkStatus status;
  final String message;
  final String? checkoutRequestId;

  const MpesaStkResult({
    required this.status,
    required this.message,
    this.checkoutRequestId,
  });

  bool get isPaid => status == MpesaStkStatus.paid;
}

class MpesaService {
  MpesaService._();

  /// Normalizes Kenyan phone numbers (07xx, 01xx, +254xx, 254xx) to 2547xxxxxxxx / 2541xxxxxxxx.
  /// Returns null if invalid.
  static String? normalizeKenyanPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10 && (digits.startsWith('07') || digits.startsWith('01'))) {
      return '254${digits.substring(1)}';
    }
    if (digits.length == 12 && (digits.startsWith('2547') || digits.startsWith('2541'))) {
      return digits;
    }
    if (digits.length == 9 && (digits.startsWith('7') || digits.startsWith('1'))) {
      return '254$digits';
    }
    return null;
  }

  /// Initiates an M-Pesa STK Push via the `mpesa-stk-push` Supabase Edge Function.
  static Future<String> initiateStkPush({
    required String phone254,
    required double amount,
    String accountReference = 'GalaxyThuo',
    String transactionDesc = 'POS Sale',
  }) async {
    try {
      final res = await Supabase.instance.client.functions
          .invoke(
            'mpesa-stk-push',
            body: {
              'phoneNumber': phone254,
              'amount': amount.ceil(),
              'accountReference': accountReference,
              'transactionDesc': transactionDesc,
            },
          )
          .timeout(const Duration(seconds: 20));

      final data = res.data;
      if (data is Map && data['CheckoutRequestID'] != null) {
        return data['CheckoutRequestID'].toString();
      }
      final errMsg = data is Map ? (data['error']?.toString() ?? 'STK Push failed') : 'STK Push failed';
      throw StateError(errMsg);
    } on FunctionException catch (e) {
      final details = e.details;
      final msg = details is Map && details['error'] != null
          ? details['error'].toString()
          : 'M-Pesa request failed (${e.status}).';
      throw StateError(msg);
    } catch (e) {
      if (NetworkExceptionClassifier.isNetworkException(e)) {
        throw StateError('No internet connection. Use Manual M-Pesa or check your network.');
      }
      rethrow;
    }
  }

  /// Polls `mpesa-stk-query` until payment succeeds, is cancelled, or times out.
  static Future<MpesaStkResult> pollStkStatus({
    required String checkoutRequestId,
    Duration timeout = const Duration(seconds: 60),
    Duration interval = const Duration(seconds: 4),
    bool Function()? isCancelled,
  }) async {
    final deadline = DateTime.now().add(timeout);

    // Wait briefly so the customer has time to receive the prompt
    await Future.delayed(const Duration(seconds: 4));

    while (DateTime.now().isBefore(deadline)) {
      if (isCancelled?.call() == true) {
        return MpesaStkResult(
          status: MpesaStkStatus.cancelled,
          message: 'STK check cancelled.',
          checkoutRequestId: checkoutRequestId,
        );
      }

      try {
        final res = await Supabase.instance.client.functions
            .invoke(
              'mpesa-stk-query',
              body: {'checkoutRequestId': checkoutRequestId},
            )
            .timeout(const Duration(seconds: 12));

        final data = res.data;
        if (data is Map) {
          final resultCode = data['ResultCode']?.toString();
          final resultDesc = data['ResultDesc']?.toString() ?? '';

          if (resultCode == '0') {
            return MpesaStkResult(
              status: MpesaStkStatus.paid,
              message: 'M-Pesa payment confirmed!',
              checkoutRequestId: checkoutRequestId,
            );
          }
          if (resultCode == '1032') {
            return MpesaStkResult(
              status: MpesaStkStatus.cancelled,
              message: 'Customer cancelled the M-Pesa prompt.',
              checkoutRequestId: checkoutRequestId,
            );
          }
          if (resultCode != null && resultCode.isNotEmpty) {
            return MpesaStkResult(
              status: MpesaStkStatus.failed,
              message: resultDesc.isNotEmpty ? resultDesc : 'M-Pesa payment failed (code $resultCode).',
              checkoutRequestId: checkoutRequestId,
            );
          }
        }
      } catch (_) {
        // Transient query error (e.g. "Transaction is being processed"); keep polling
      }

      await Future.delayed(interval);
    }

    return MpesaStkResult(
      status: MpesaStkStatus.timeout,
      message: 'Timed out waiting for M-Pesa PIN. If customer paid, tap Complete Sale manually.',
      checkoutRequestId: checkoutRequestId,
    );
  }
}
