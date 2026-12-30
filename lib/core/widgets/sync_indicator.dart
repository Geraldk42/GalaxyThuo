import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../sync/sync_provider.dart';

class SyncIndicator extends ConsumerWidget {
  const SyncIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);

    final (icon, tooltipText, color, bg) = switch (syncState.status) {
      SyncStatus.synced => (
          Icons.cloud_done_rounded,
          'Cloud Synced (Tap to sync)',
          const Color(0xFF10B981),
          const Color(0xFFE8F5E9),
        ),
      SyncStatus.syncing => (
          Icons.sync_rounded,
          'Syncing with Supabase...',
          const Color(0xFF1565C0),
          const Color(0xFFE3F2FD),
        ),
      SyncStatus.offline => (
          Icons.cloud_off_rounded,
          'Offline (Tap to retry)',
          const Color(0xFFF59E0B),
          const Color(0xFFFEF3C7),
        ),
      SyncStatus.error => (
          Icons.error_outline_rounded,
          'Sync Error (Tap to retry)',
          const Color(0xFFEF4444),
          const Color(0xFFFEE2E2),
        ),
    };

    return Tooltip(
      message: tooltipText,
      child: InkWell(
        onTap: () {
          if (syncState.status == SyncStatus.syncing) return;
          ref.read(syncProvider.notifier).syncNow();

          final lastSynced = syncState.lastSyncedAt;
          final timeStr = lastSynced != null
              ? DateFormat('hh:mm a').format(lastSynced)
              : 'Not yet';

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                syncState.status == SyncStatus.offline
                    ? 'Device is offline. Changes will sync automatically when reconnected.'
                    : 'Syncing with Supabase... (Last synced: $timeStr)',
                style: GoogleFonts.inter(fontSize: 12),
              ),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: syncState.status == SyncStatus.syncing
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: color,
                  ),
                )
              : Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}
