import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../network/network_exception_classifier.dart';
import '../services/crash_logger_service.dart';
import 'models/staff_member.dart';
import 'pin_service.dart';

export 'models/staff_member.dart';

const _staffStorageKey = 'pos_staff_members';

/// Provider for the FlutterSecureStorage instance
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

/// Notifier that manages local staff accounts (offline-first)
class StaffDirectoryNotifier extends StateNotifier<List<StaffMember>> {
  final FlutterSecureStorage _storage;

  static List<StaffMember> defaultStaff() {
    final ownerSalt = PinService.generateSalt();
    final cashierSalt = PinService.generateSalt();

    return [
      StaffMember(
        id: 'staff-owner',
        name: 'Store Owner',
        role: StaffRole.owner,
        pinSalt: ownerSalt,
        pinHash: PinService.hashPin('1234', ownerSalt),
        isActive: true,
        createdAt: DateTime(2026, 1, 1),
      ),
      StaffMember(
        id: 'staff-cashier-1',
        name: 'Cashier 1',
        role: StaffRole.cashier,
        pinSalt: cashierSalt,
        pinHash: PinService.hashPin('0000', cashierSalt),
        isActive: true,
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
  }

  StaffDirectoryNotifier(this._storage) : super(defaultStaff()) {
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    try {
      final jsonStr = await _storage.read(key: _staffStorageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final list = jsonDecode(jsonStr) as List<dynamic>;
        state = list.map((item) => StaffMember.fromJson(item as Map<String, dynamic>)).toList();
      } else {
        await _saveStaff(state);
      }
    } catch (_) {
      // Keep default state
    }
  }

  Future<void> _saveStaff(List<StaffMember> members) async {
    final encoded = jsonEncode(members.map((m) => m.toJson()).toList());
    await _storage.write(key: _staffStorageKey, value: encoded);
  }

  Future<void> addStaff({
    required String name,
    required StaffRole role,
    required String pin,
    String? shopId,
  }) async {
    final salt = PinService.generateSalt();
    final hash = PinService.hashPin(pin, salt);
    final newMember = StaffMember(
      id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      role: role,
      pinSalt: salt,
      pinHash: hash,
      shopId: shopId,
      isActive: true,
      createdAt: DateTime.now(),
    );

    state = [...state, newMember];
    await _saveStaff(state);
    unawaited(_pushStaffMember(newMember));
  }

  Future<void> assignStaffShop(String staffId, String? shopId) async {
    final idx = state.indexWhere((s) => s.id == staffId);
    if (idx < 0) return;

    final updated = shopId == null
        ? state[idx].copyWith(clearShopId: true)
        : state[idx].copyWith(shopId: shopId);
    state = [
      for (int i = 0; i < state.length; i++)
        if (i == idx) updated else state[i],
    ];
    await _saveStaff(state);
    unawaited(_pushStaffMember(updated));
  }

  Future<void> updateStaffDetails({
    required String staffId,
    required String name,
    StaffRole? role,
    String? shopId,
    bool updateShop = false,
  }) async {
    final idx = state.indexWhere((s) => s.id == staffId);
    if (idx < 0) return;

    final current = state[idx];
    final updated = current.copyWith(
      name: name.trim().isEmpty ? current.name : name.trim(),
      role: role ?? current.role,
      shopId: updateShop ? shopId : current.shopId,
      clearShopId: updateShop && shopId == null,
    );
    state = [
      for (int i = 0; i < state.length; i++)
        if (i == idx) updated else state[i],
    ];
    await _saveStaff(state);
    unawaited(_pushStaffMember(updated));
  }

  Future<bool> updateStaffPin({
    required String staffId,
    required String newPin,
  }) async {
    if (newPin.length != 4 || int.tryParse(newPin) == null) return false;

    final idx = state.indexWhere((s) => s.id == staffId);
    if (idx < 0) return false;

    final salt = PinService.generateSalt();
    final hash = PinService.hashPin(newPin, salt);
    final updated = state[idx].copyWith(pinSalt: salt, pinHash: hash);

    state = [
      for (int i = 0; i < state.length; i++)
        if (i == idx) updated else state[i],
    ];
    await _saveStaff(state);
    unawaited(_pushStaffMember(updated));
    return true;
  }

  Future<void> toggleStaffActive(String staffId) async {
    final idx = state.indexWhere((s) => s.id == staffId);
    if (idx < 0) return;

    final updated = state[idx].copyWith(isActive: !state[idx].isActive);
    state = [
      for (int i = 0; i < state.length; i++)
        if (i == idx) updated else state[i],
    ];
    await _saveStaff(state);
    unawaited(_pushStaffMember(updated));
  }

  SupabaseClient? _tryGetClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pushStaffMember(StaffMember member) async {
    final client = _tryGetClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    try {
      final payload = <String, dynamic>{
        'id': member.id,
        'user_id': userId,
        'name': member.name,
        'role': member.role.name,
        'pin_hash': member.pinHash,
        'pin_salt': member.pinSalt,
        if (member.shopId != null) 'shop_id': member.shopId,
        'is_active': member.isActive,
        'created_at': member.createdAt.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      try {
        await client
            .from('staff_members')
            .upsert(payload, onConflict: 'user_id,id')
            .timeout(const Duration(seconds: 10));
      } catch (e) {
        if (e.toString().toLowerCase().contains('shop_id')) {
          payload.remove('shop_id');
          await client
              .from('staff_members')
              .upsert(payload, onConflict: 'user_id,id')
              .timeout(const Duration(seconds: 10));
        } else {
          rethrow;
        }
      }
    } catch (e) {
      debugPrint('StaffDirectoryNotifier: push skipped ($e)');
    }
  }

  /// Pull cashiers/owners for the signed-in Store Owner and push any local-only staff.
  Future<void> syncWithCloud() async {
    final client = _tryGetClient();
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    try {
      final rows = await client
          .from('staff_members')
          .select()
          .eq('user_id', userId)
          .timeout(const Duration(seconds: 12));

      final remoteList = (rows as List<dynamic>).map((raw) {
        final m = raw as Map<String, dynamic>;
        return StaffMember(
          id: m['id'] as String,
          name: m['name'] as String,
          role: StaffRole.values.byName(m['role'] as String? ?? 'cashier'),
          pinHash: m['pin_hash'] as String,
          pinSalt: m['pin_salt'] as String,
          shopId: m['shop_id'] as String?,
          isActive: m['is_active'] as bool? ?? true,
          createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
        );
      }).toList();

      final remoteIds = {for (final r in remoteList) r.id};
      final localOnly = state.where((s) => !remoteIds.contains(s.id)).toList();

      // Push any locally created staff that aren't in Supabase yet
      for (final local in localOnly) {
        await _pushStaffMember(local);
      }

      if (remoteList.isNotEmpty) {
        final mergedMap = <String, StaffMember>{
          for (final l in state) l.id: l,
        };
        for (final r in remoteList) {
          final existing = mergedMap[r.id];
          // If local default owner/cashier already changed from factory PIN while remote is still factory, keep local
          if (existing != null && !existing.isDefaultPin && r.isDefaultPin) {
            await _pushStaffMember(existing);
          } else {
            mergedMap[r.id] = r;
          }
        }
        final merged = mergedMap.values.toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        if (mounted) {
          state = merged;
          await _saveStaff(merged);
        }
      }
    } catch (e) {
      debugPrint('StaffDirectoryNotifier: syncWithCloud skipped ($e)');
    }
  }
}

final staffDirectoryProvider =
    StateNotifierProvider<StaffDirectoryNotifier, List<StaffMember>>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return StaffDirectoryNotifier(storage);
});

/// Currently active staff member operator
class CurrentStaffNotifier extends StateNotifier<StaffMember> {
  final Ref _ref;

  CurrentStaffNotifier(this._ref, StaffMember initial) : super(initial);

  /// Authenticate and switch to a staff member using their 4-digit PIN.
  /// Cashiers can only log in when the device's active shop matches their assigned shop.
  Future<bool> switchStaff({
    required String staffId,
    required String pin,
    String? activeShopId,
  }) async {
    final staffList = _ref.read(staffDirectoryProvider);
    final target = staffList.where((s) => s.id == staffId && s.isActive).firstOrNull;
    if (target == null) return false;

    if (target.isCashier && activeShopId != null) {
      final assignedShop = target.shopId ?? 'shop-main';
      if (assignedShop != activeShopId) {
        return false;
      }
    }

    final computedHash = PinService.hashPin(pin.trim(), target.pinSalt);
    if (computedHash == target.pinHash) {
      state = target;
      return true;
    }
    return false;
  }

  /// Verify if a PIN belongs to ANY active Owner (for manager-override)
  bool verifyOwnerPin(String pin) {
    final staffList = _ref.read(staffDirectoryProvider);
    final owners = staffList.where((s) => s.isOwner && s.isActive);
    for (final owner in owners) {
      if (PinService.hashPin(pin.trim(), owner.pinSalt) == owner.pinHash) {
        return true;
      }
    }
    return false;
  }
  /// Refresh the current staff member's metadata if their record changed in staffDirectoryProvider
  /// without ever silently switching to a different user (e.g. from Cashier back to Owner).
  void syncCurrentStaffFromDirectory(List<StaffMember> directory) {
    final match = directory.where((s) => s.id == state.id).firstOrNull;
    if (match != null && match.isActive) {
      state = match;
    } else if (match != null && !match.isActive) {
      // Only if the currently active operator was explicitly deactivated, fall back to active staff
      final fallback = directory.where((s) => s.isActive).firstOrNull;
      if (fallback != null) state = fallback;
    }
  }
}

final currentStaffProvider =
    StateNotifierProvider<CurrentStaffNotifier, StaffMember>((ref) {
  final allStaff = ref.read(staffDirectoryProvider);
  // Default to the first owner, or first active staff member on initial boot
  final initial = allStaff.where((s) => s.isOwner && s.isActive).firstOrNull ??
      allStaff.firstOrNull ??
      StaffMember(
        id: 'staff-owner',
        name: 'Store Owner',
        role: StaffRole.owner,
        pinSalt: '',
        pinHash: '',
        createdAt: DateTime.now(),
      );

  final notifier = CurrentStaffNotifier(ref, initial);
  ref.listen<List<StaffMember>>(staffDirectoryProvider, (_, next) {
    notifier.syncCurrentStaffFromDirectory(next);
  });
  return notifier;
});

/// Convenience role checks
final isOwnerProvider = Provider<bool>((ref) {
  final current = ref.watch(currentStaffProvider);
  return current.isOwner;
});

final canAccessReportsProvider = Provider<bool>((ref) {
  return ref.watch(isOwnerProvider);
});

final canAccessSettingsProvider = Provider<bool>((ref) {
  return ref.watch(isOwnerProvider);
});

/// Supabase Cloud User state stream with graceful network error handling
final supabaseAuthUserProvider = StreamProvider<User?>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange
      .handleError((error, stackTrace) {
        // Handle transient network drops during token refresh gracefully
        if (NetworkExceptionClassifier.isNetworkException(error)) {
          CrashLoggerService.logInfo(
            'Supabase auth token refresh paused (offline/network reset): $error',
            category: ErrorCategory.network,
          );
        } else {
          CrashLoggerService.logWarning(
            'Supabase auth state stream error: $error',
            category: ErrorCategory.auth,
          );
        }
      })
      .map((data) => data.session?.user);
});

/// Checks whether the Owner PIN is still set to the default '1234'
final defaultPinAlertProvider = FutureProvider<bool>((ref) async {
  final pinService = PinService(ref.watch(secureStorageProvider));
  return pinService.isUsingDefaultPin();
});
