import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TaxSettings {
  final bool isEnabled;
  final double rate; // percentage e.g. 16.0

  const TaxSettings({
    this.isEnabled = false,
    this.rate = 16.0,
  });

  TaxSettings copyWith({bool? isEnabled, double? rate}) {
    return TaxSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      rate: rate ?? this.rate,
    );
  }
}

class TaxSettingsNotifier extends StateNotifier<TaxSettings> {
  static const _taxEnabledKey = 'tax_enabled';
  static const _taxRateKey = 'tax_rate';
  final FlutterSecureStorage _storage;
  Future<void>? _initFuture;

  TaxSettingsNotifier([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(),
        super(const TaxSettings()) {
    _initFuture = _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final enabledVal = await _storage.read(key: _taxEnabledKey);
      final rateVal = await _storage.read(key: _taxRateKey);

      final isEnabled = enabledVal != null ? enabledVal.toLowerCase() == 'true' : state.isEnabled;
      final rate = rateVal != null ? (double.tryParse(rateVal) ?? state.rate) : state.rate;

      if (mounted) {
        state = state.copyWith(isEnabled: isEnabled, rate: rate);
      }
    } catch (_) {}
  }

  Future<void> setTaxEnabled(bool enabled) async {
    await _initFuture;
    state = state.copyWith(isEnabled: enabled);
    try {
      await _storage.write(key: _taxEnabledKey, value: enabled ? 'true' : 'false');
    } catch (_) {}
  }

  Future<void> setTaxRate(double rate) async {
    await _initFuture;
    final clamped = rate.clamp(0.0, 100.0);
    state = state.copyWith(rate: clamped);
    try {
      await _storage.write(key: _taxRateKey, value: clamped.toString());
    } catch (_) {}
  }

  Future<void> toggleTax() async {
    await setTaxEnabled(!state.isEnabled);
  }
}

final taxSettingsProvider = StateNotifierProvider<TaxSettingsNotifier, TaxSettings>((ref) {
  return TaxSettingsNotifier();
});

/// Backward-compatible boolean provider
final taxEnabledProvider = Provider<bool>((ref) {
  return ref.watch(taxSettingsProvider).isEnabled;
});

final taxRateProvider = Provider<double>((ref) {
  return ref.watch(taxSettingsProvider).rate;
});
