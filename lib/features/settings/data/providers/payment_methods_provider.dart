import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../sell/data/providers/cart_provider.dart';

class PaymentMethodsSettings {
  final bool cashEnabled;
  final bool mpesaEnabled;
  final bool cardEnabled;

  const PaymentMethodsSettings({
    this.cashEnabled = true,
    this.mpesaEnabled = true,
    this.cardEnabled = true,
  });

  PaymentMethodsSettings copyWith({
    bool? cashEnabled,
    bool? mpesaEnabled,
    bool? cardEnabled,
  }) {
    return PaymentMethodsSettings(
      cashEnabled: cashEnabled ?? this.cashEnabled,
      mpesaEnabled: mpesaEnabled ?? this.mpesaEnabled,
      cardEnabled: cardEnabled ?? this.cardEnabled,
    );
  }

  List<PaymentMethod> get activeMethods {
    final list = <PaymentMethod>[];
    if (cashEnabled) list.add(PaymentMethod.cash);
    if (mpesaEnabled) list.add(PaymentMethod.mpesa);
    if (cardEnabled) list.add(PaymentMethod.card);
    if (list.isEmpty) list.add(PaymentMethod.cash); // Fallback to cash if all disabled
    return list;
  }
}

class PaymentMethodsNotifier extends StateNotifier<PaymentMethodsSettings> {
  static const _cashKey = 'pay_cash_enabled';
  static const _mpesaKey = 'pay_mpesa_enabled';
  static const _cardKey = 'pay_card_enabled';
  final FlutterSecureStorage _storage;
  Future<void>? _initFuture;

  PaymentMethodsNotifier([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(),
        super(const PaymentMethodsSettings()) {
    _initFuture = _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final cash = await _storage.read(key: _cashKey);
      final mpesa = await _storage.read(key: _mpesaKey);
      final card = await _storage.read(key: _cardKey);

      if (mounted) {
        state = state.copyWith(
          cashEnabled: cash != null ? cash == 'true' : state.cashEnabled,
          mpesaEnabled: mpesa != null ? mpesa == 'true' : state.mpesaEnabled,
          cardEnabled: card != null ? card == 'true' : state.cardEnabled,
        );
      }
    } catch (_) {}
  }

  Future<void> toggleCash() async {
    await _initFuture;
    if (state.cashEnabled && !state.mpesaEnabled && !state.cardEnabled) return; // At least one required
    final updated = !state.cashEnabled;
    state = state.copyWith(cashEnabled: updated);
    await _storage.write(key: _cashKey, value: updated.toString());
  }

  Future<void> toggleMpesa() async {
    await _initFuture;
    if (state.mpesaEnabled && !state.cashEnabled && !state.cardEnabled) return;
    final updated = !state.mpesaEnabled;
    state = state.copyWith(mpesaEnabled: updated);
    await _storage.write(key: _mpesaKey, value: updated.toString());
  }

  Future<void> toggleCard() async {
    await _initFuture;
    if (state.cardEnabled && !state.cashEnabled && !state.mpesaEnabled) return;
    final updated = !state.cardEnabled;
    state = state.copyWith(cardEnabled: updated);
    await _storage.write(key: _cardKey, value: updated.toString());
  }
}

final paymentMethodsProvider =
    StateNotifierProvider<PaymentMethodsNotifier, PaymentMethodsSettings>((ref) {
  return PaymentMethodsNotifier();
});
