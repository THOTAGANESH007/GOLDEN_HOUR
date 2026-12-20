import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../profile/data/profile_models.dart';
import '../../profile/domain/profile_provider.dart';
import '../data/reminder_models.dart';
import '../domain/reminder_provider.dart';
import '../../../core/localization/l10n.dart';

class AddReminderScreen extends ConsumerStatefulWidget {
  final MedicationItem? initialMedication;

  const AddReminderScreen({super.key, this.initialMedication});

  @override
  ConsumerState<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends ConsumerState<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;

  final List<TimeOfDay> _selectedTimes = [];
  final Set<int> _selectedDays = {1, 2, 3, 4, 5, 6, 7};
  int _snoozeMinutes = 15;
  String? _validationError;

  static const List<int> _snoozeOptions = [5, 10, 15, 30];
  static const List<(int, String)> _weekdayOptions = [
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMedication;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _dosageController = TextEditingController(text: initial?.dosage ?? '');
    if (initial != null && initial.reminderTimes.isNotEmpty) {
      _selectedTimes.addAll(
        initial.reminderTimes.map(MedicationReminder.parseTimeOfDay),
      );
    } else {
      _selectedTimes.add(const TimeOfDay(hour: 8, minute: 0));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  void _selectProfileMedication(MedicationItem med) {
    setState(() {
      _nameController.text = med.name;
      _dosageController.text = med.dosage;
      if (med.reminderTimes.isNotEmpty) {
        _selectedTimes
          ..clear()
          ..addAll(med.reminderTimes.map(MedicationReminder.parseTimeOfDay));
      }
      _validationError = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null) return;
    final formatted = MedicationReminder.formatTimeOfDay(picked);
    final exists = _selectedTimes.any(
      (t) => MedicationReminder.formatTimeOfDay(t) == formatted,
    );
    if (!exists) {
      setState(() {
        _selectedTimes.add(picked);
        _validationError = null;
      });
    }
  }

  Future<void> _saveReminder() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) return;

    if (_selectedTimes.isEmpty) {
      setState(() {
        _validationError = 'Add at least one reminder time.';
      });
      return;
    }

    if (_selectedDays.isEmpty) {
      setState(() {
        _validationError = 'Select at least one repeat day.';
      });
      return;
    }

    setState(() => _validationError = null);

    final sortedDays = _selectedDays.toList()..sort();
    final created =
        await ref.read(reminderNotifierProvider.notifier).createReminder(
              medicationName: _nameController.text.trim(),
              dosage: _dosageController.text.trim().isNotEmpty
                  ? _dosageController.text.trim()
                  : null,
              times: List<TimeOfDay>.from(_selectedTimes),
              days: sortedDays,
              snoozeMinutes: _snoozeMinutes,
            );

    if (!mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n
              .remindersScheduledReminderForCreatedMedicationname(
                  created.medicationName)),
          backgroundColor: AppColors.success,
        ),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go('/reminders');
        }
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reminderNotifierProvider);
    final profileMeds = ref.watch(
      profileNotifierProvider.select((s) => s.profile?.medications ?? const []),
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.remindersAddMedicationReminder),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (profileMeds.isNotEmpty) ...[
                  Text(
                    context.l10n.remindersLinkExistingProfileMedication,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: profileMeds
                        .map(
                          (med) => ActionChip(
                            avatar:
                                const Icon(Icons.medication_rounded, size: 16),
                            label: Text(
                              med.dosage.isNotEmpty
                                  ? '${med.name} (${med.dosage})'
                                  : med.name,
                            ),
                            onPressed: () => _selectProfileMedication(med),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  key: const Key('reminder_med_name_field'),
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: context.l10n.remindersMedicationName,
                    hintText: context.l10n.remindersEGMetformin,
                    prefixIcon: const Icon(Icons.medication_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return context.l10n.remindersMedicationNameIsRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('reminder_dosage_field'),
                  controller: _dosageController,
                  decoration: InputDecoration(
                    labelText: context.l10n.remindersDosageOptional,
                    hintText: context.l10n.remindersEG500mg,
                    prefixIcon: const Icon(Icons.science_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.remindersReminderTimes,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Flexible(
                      child: TextButton.icon(
                        key: const Key('add_time_button'),
                        onPressed: _pickTime,
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: Text(context.l10n.remindersAddTime),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _selectedTimes
                      .map(
                        (time) => InputChip(
                          key: Key(
                            'time_chip_${MedicationReminder.formatTimeOfDay(time)}',
                          ),
                          label: Text(MedicationReminder.formatTimeOfDay(time)),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () {
                            setState(() {
                              _selectedTimes.remove(time);
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.remindersRepeatDays,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _weekdayOptions.map((entry) {
                    final day = entry.$1;
                    final label = entry.$2;
                    final selected = _selectedDays.contains(day);
                    return FilterChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedDays.add(day);
                          } else {
                            _selectedDays.remove(day);
                          }
                          _validationError = null;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.remindersSnoozeDuration,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _snoozeOptions
                      .map(
                        (mins) => ChoiceChip(
                          label: Text(context.l10n.remindersMinsMin(mins)),
                          selected: _snoozeMinutes == mins,
                          onSelected: (_) {
                            setState(() => _snoozeMinutes = mins);
                          },
                        ),
                      )
                      .toList(),
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _validationError!,
                    key: const Key('reminder_validation_error'),
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.errorMessage!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('save_reminder_button'),
                  onPressed: state.isSaving ? null : _saveReminder,
                  icon: state.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.alarm_on_rounded),
                  label: Text(
                    state.isSaving
                        ? context.l10n.remindersScheduling
                        : context.l10n.remindersSaveReminder,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
