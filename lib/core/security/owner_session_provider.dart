import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pin_service.dart';

final pinServiceProvider = Provider<PinService>((ref) {
  return PinService();
});

final ownerSessionProvider =
    StateNotifierProvider<OwnerSessionNotifier, bool>((ref) {
  final service = ref.watch(pinServiceProvider);
  return OwnerSessionNotifier(service);
});

class OwnerSessionNotifier extends StateNotifier<bool> {
  final PinService _pinService;

  OwnerSessionNotifier(this._pinService) : super(false);

  /// Attempt to unlock owner mode
  Future<bool> unlock(String pin) async {
    final success = await _pinService.verifyPin(pin);
    if (success) {
      state = true;
    }
    return success;
  }

  /// Manually lock owner session
  void lock() {
    state = false;
  }
}
