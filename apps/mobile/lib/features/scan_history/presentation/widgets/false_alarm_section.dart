import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/scan_models.dart';
import '../../domain/scan_history_provider.dart';
import '../../../../core/localization/l10n.dart';

/// "Mark as False Alarm" with its safety cooldown: the button stays locked
/// until 60 s after the scan so it can't cancel an alert mid-triage.
class FalseAlarmSection extends ConsumerStatefulWidget {
  const FalseAlarmSection({super.key, required this.event});

  final ScanHistoryItem event;

  @override
  ConsumerState<FalseAlarmSection> createState() => _FalseAlarmSectionState();
}

class _FalseAlarmSectionState extends ConsumerState<FalseAlarmSection> {
  Timer? _timer;
  int _secondsRemaining = 0;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void didUpdateWidget(FalseAlarmSection old) {
    super.didUpdateWidget(old);
    // A different or freshly loaded event restarts the cooldown.
    if (old.event.id != widget.event.id ||
        old.event.isFalseAlarm != widget.event.isFalseAlarm) {
      _startCooldown();
    }
  }

  void _startCooldown() {
    _timer?.cancel();
    final remaining = widget.event.isFalseAlarm
        ? 0
        : widget.event.secondsUntilFalseAlarmAvailable;
    _secondsRemaining = remaining > 0 ? remaining : 0;
    if (_secondsRemaining == 0) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsRemaining -= 1);
      if (_secondsRemaining <= 0) {
        _secondsRemaining = 0;
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _confirm() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.notificationsMarkAsFalseAlarm),
        content: Text(
          context.l10n.scanHistoryThisWillFlagTheScan,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.contactsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
            child: Text(context.l10n.scanHistoryMarkFalseAlarm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref
        .read(scanHistoryNotifierProvider.notifier)
        .markFalseAlarm(widget.event.id);
    if (!mounted) return;
    final error = ref.read(scanHistoryNotifierProvider).errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? context.l10n.scanHistoryScanEventSuccessfullyMarkedAs
            : (error ?? context.l10n.scanHistoryUpdateFailed)),
        backgroundColor: ok ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    if (widget.event.isFalseAlarm) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline_rounded,
                color: AppColors.success, size: 20),
            const SizedBox(width: 8),
            Text(context.l10n.scanHistoryMarkedAsFalseAlarm,
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: onSurface)),
          ],
        ),
      );
    }

    final isMarking = ref.watch(
        scanHistoryNotifierProvider.select((s) => s.isMarkingFalseAlarm));
    final locked = _secondsRemaining > 0;
    final color = locked ? theme.colorScheme.outline : AppColors.warning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: (locked || isMarking) ? null : _confirm,
          icon: isMarking
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(Icons.report_gmailerrorred_rounded, color: color),
          label: Text(
            locked
                ? context.l10n.scanHistoryFalseAlarmAvailableInSecondsremaining(
                    _secondsRemaining)
                : context.l10n.scanHistoryMarkAsFalseAlarm,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
              color: locked
                  ? theme.colorScheme.outline.withValues(alpha: 0.3)
                  : AppColors.warning.withValues(alpha: 0.6),
            ),
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          locked
              ? context.l10n.scanHistorySecurityCooldownFalseAlarmButton
              : context.l10n.scanHistoryTapToMarkThisScan,
          style:
              TextStyle(fontSize: 11, color: onSurface.withValues(alpha: 0.65)),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
