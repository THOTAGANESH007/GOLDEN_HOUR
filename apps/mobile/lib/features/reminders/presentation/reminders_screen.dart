import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/reminder_models.dart';
import '../domain/reminder_provider.dart';
import '../../../core/localization/l10n.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  static const List<String> _dayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(reminderNotifierProvider.notifier).loadReminders(),
    );
  }

  String _formatDays(List<int> days) {
    if (days.length == 7) return 'Every Day';
    if (days.length == 5 &&
        days.contains(1) &&
        days.contains(2) &&
        days.contains(3) &&
        days.contains(4) &&
        days.contains(5)) {
      return 'Weekdays';
    }
    return days
        .where((d) => d >= 1 && d <= 7)
        .map((d) => _dayLabels[d - 1])
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reminderNotifierProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.remindersMedicationReminders),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_reminder_fab'),
        onPressed: () => context.push('/reminders/add'),
        icon: const Icon(Icons.add_alarm_rounded),
        label: Text(context.l10n.remindersAddReminder),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(reminderNotifierProvider.notifier).loadReminders(),
          child: state.isLoading && state.reminders.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : state.reminders.isEmpty
                  ? ListView(
                      padding: AppSpacing.screenPadding,
                      children: [
                        if (state.errorMessage != null)
                          _ErrorBanner(message: state.errorMessage!),
                        const SizedBox(height: 48),
                        const Icon(
                          Icons.medication_liquid_rounded,
                          size: 64,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.remindersNoMedicationRemindersYet,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.remindersScheduleDailyPillAlertsLinked,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: FilledButton.icon(
                            onPressed: () => context.push('/reminders/add'),
                            icon: const Icon(Icons.add_alarm_rounded),
                            label: Text(
                                context.l10n.remindersScheduleFirstReminder),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: AppSpacing.screenPadding.copyWith(bottom: 88),
                      itemCount: state.reminders.length +
                          (state.errorMessage != null ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (state.errorMessage != null && index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ErrorBanner(message: state.errorMessage!),
                          );
                        }
                        final rIndex =
                            state.errorMessage != null ? index - 1 : index;
                        final reminder = state.reminders[rIndex];
                        return _ReminderCard(
                          reminder: reminder,
                          daysSummary: _formatDays(reminder.days),
                          onToggleActive: (val) => ref
                              .read(reminderNotifierProvider.notifier)
                              .toggleActive(reminder, val),
                          onMarkTaken: () async {
                            final log = await ref
                                .read(reminderNotifierProvider.notifier)
                                .logTaken(
                                  reminder.id,
                                  scheduledTime:
                                      reminder.formattedTimes.isNotEmpty
                                          ? reminder.formattedTimes.first
                                          : null,
                                );
                            if (context.mounted && log != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n
                                      .remindersMarkedReminderMedicationnameAsTaken(
                                          reminder.medicationName)),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          },
                          onSnooze: () async {
                            await ref
                                .read(reminderNotifierProvider.notifier)
                                .snoozeReminder(
                                  reminderId: reminder.id,
                                  medicationName: reminder.medicationName,
                                  scheduledTime:
                                      reminder.formattedTimes.isNotEmpty
                                          ? reminder.formattedTimes.first
                                          : null,
                                  snoozeMinutes: reminder.snoozeMinutes,
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n
                                      .remindersSnoozedReminderMedicationnameForReminder(
                                          reminder.medicationName,
                                          reminder.snoozeMinutes)),
                                ),
                              );
                            }
                          },
                          onDelete: () => ref
                              .read(reminderNotifierProvider.notifier)
                              .deleteReminder(reminder),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final MedicationReminder reminder;
  final String daysSummary;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onMarkTaken;
  final VoidCallback onSnooze;
  final VoidCallback onDelete;

  const _ReminderCard({
    required this.reminder,
    required this.daysSummary,
    required this.onToggleActive,
    required this.onMarkTaken,
    required this.onSnooze,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final takenCount = reminder.logs.where((l) => l.status == 'taken').length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.infoLight,
                  child: Icon(Icons.medication_rounded, color: AppColors.info),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.dosage != null && reminder.dosage!.isNotEmpty
                            ? '${reminder.medicationName} (${reminder.dosage})'
                            : reminder.medicationName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n
                            .remindersDayssummarySnoozeReminderSnoozeminutesMin(
                                daysSummary, reminder.snoozeMinutes),
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: reminder.isActive,
                  onChanged: onToggleActive,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: reminder.formattedTimes
                  .map(
                    (t) => Chip(
                      avatar: const Icon(Icons.access_time_rounded, size: 16),
                      label: Text(
                        t,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (takenCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        context.l10n.remindersDosesTaken(takenCount),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: onSnooze,
                    icon: const Icon(Icons.snooze_rounded, size: 16),
                    label: Text(context.l10n
                        .remindersSnoozeReminderSnoozeminutesM(
                            reminder.snoozeMinutes)),
                  ),
                  FilledButton.icon(
                    onPressed: onMarkTaken,
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(context.l10n.remindersTaken2),
                  ),
                  IconButton(
                    tooltip: context.l10n.remindersDeleteReminder,
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.error),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
