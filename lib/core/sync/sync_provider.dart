import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/sell/data/providers/database_provider.dart';
import '../providers/multi_shop_provider.dart';
import '../security/auth_state_provider.dart';
import 'sync_engine.dart';

enum SyncStatus { synced, syncing, offline, error }

class SyncState {
  final SyncStatus status;
  final DateTime? lastSyncedAt;
  final int unsyncedOrdersCount;
  final String? errorMessage;

  const SyncState({
    required this.status,
    this.lastSyncedAt,
    this.unsyncedOrdersCount = 0,
    this.errorMessage,
  });

  SyncState copyWith({
    SyncStatus? status,
    DateTime? lastSyncedAt,
    int? unsyncedOrdersCount,
    String? errorMessage,
  }) {
    return SyncState(
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      unsyncedOrdersCount: unsyncedOrdersCount ?? this.unsyncedOrdersCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final db = ref.watch(databaseProvider);
  final client = Supabase.instance.client;
  return SyncEngine(db: db, client: client);
});

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return SyncNotifier(engine, ref);
});

final isOfflineProvider = Provider<bool>((ref) {
  final syncState = ref.watch(syncProvider);
  return syncState.status == SyncStatus.offline;
});

class SyncNotifier extends StateNotifier<SyncState> {
  final SyncEngine _engine;
  final Ref _ref;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  SyncNotifier(this._engine, this._ref)
      : super(const SyncState(status: SyncStatus.synced)) {
    _initConnectivityListener();
  }

  void _initConnectivityListener() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final isOffline = results.every((r) => r == ConnectivityResult.none);
      if (isOffline) {
        state = state.copyWith(status: SyncStatus.offline);
      } else {
        // If we were offline and now connected, auto-sync
        if (state.status == SyncStatus.offline) {
          syncNow();
        }
      }
    });

    // Initial check
    checkInitialStatus();
  }

  Future<void> checkInitialStatus() async {
    try {
      final results = await Connectivity().checkConnectivity();
      final isOffline = results.every((r) => r == ConnectivityResult.none);
      if (isOffline) {
        state = state.copyWith(status: SyncStatus.offline);
      } else {
        // Only run background sync if an account is linked to Supabase
        if (Supabase.instance.client.auth.currentUser != null) {
          syncNow();
        } else {
          state = state.copyWith(status: SyncStatus.synced, errorMessage: null);
        }
      }
    } catch (e) {
      debugPrint('Connectivity check error: $e');
    }
  }

  Future<void> syncNow() async {
    // If no Supabase cloud account is linked, operate purely locally
    if (Supabase.instance.client.auth.currentUser == null) {
      state = state.copyWith(
        status: SyncStatus.synced,
        errorMessage: null,
      );
      return;
    }

    // Check if network is available
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.every((r) => r == ConnectivityResult.none)) {
      state = state.copyWith(status: SyncStatus.offline);
      return;
    }

    state = state.copyWith(status: SyncStatus.syncing);

    final result = await _engine.syncAll();
    await _ref.read(staffDirectoryProvider.notifier).syncWithCloud();
    await _ref.read(multiShopControllerProvider).pullStoreProfileFromCloud();
    if (result.success) {
      state = state.copyWith(
        status: SyncStatus.synced,
        lastSyncedAt: DateTime.now(),
        errorMessage: null,
      );
    } else {
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: result.errorMessage,
      );
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
