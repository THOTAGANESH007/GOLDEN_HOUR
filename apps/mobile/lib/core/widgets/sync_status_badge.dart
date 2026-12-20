import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/network_monitor.dart';
import '../services/sync_queue.dart';
import '../services/sync_worker.dart';
import '../theme/app_colors.dart';
import '../localization/l10n.dart';

class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;
    final pendingCount = ref.watch(pendingSyncCountProvider).valueOrNull ?? 0;
    final syncStatus = ref.watch(syncStatusProvider).valueOrNull;

    final SyncState effectiveState;
    if (!isOnline) {
      effectiveState = SyncState.offline;
    } else if (syncStatus != null) {
      effectiveState = syncStatus.state;
    } else if (pendingCount > 0) {
      effectiveState = SyncState.syncing;
    } else {
      effectiveState = SyncState.synced;
    }

    final l = context.l10n;
    final (IconData icon, String label, Color color) = switch (effectiveState) {
      SyncState.syncing => (Icons.sync_rounded, l.syncSyncing, AppColors.info),
      SyncState.offline => (
          Icons.cloud_off_rounded,
          l.syncOffline,
          AppColors.warning
        ),
      SyncState.error => (
          Icons.sync_problem_rounded,
          l.syncRetry,
          AppColors.error
        ),
      SyncState.synced => (
          Icons.cloud_done_rounded,
          l.syncSynced,
          AppColors.success
        ),
    };

    return Tooltip(
      message: pendingCount > 0
          ? l.syncPendingTooltip(label, pendingCount)
          : l.syncUpToDateTooltip(label),
      child: InkWell(
        onTap: () => ref.read(syncWorkerProvider).processQueue(),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              if (pendingCount > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$pendingCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
