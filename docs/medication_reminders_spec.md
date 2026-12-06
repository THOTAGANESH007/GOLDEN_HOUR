# Phase 11 — Medication Reminders Design Specification

## 1. Data Model & Profile Linkage
- Linked to `MedicationItem` (`apps/mobile/lib/features/profile/data/profile_models.dart`), which carries optional `reminder_times` (`List<String>` in `"HH:mm"` format) so profile medications can pre-fill schedules directly.
- Dedicated `MedicationReminder` model (`apps/mobile/lib/features/reminders/data/reminder_models.dart`):
  - `id` (`String` / UUID)
  - `userId` (`String`)
  - `medicationName` (`String`, e.g., `"Metformin"`)
  - `dosage` (`String?`, e.g., `"500mg"`)
  - `times` (`List<TimeOfDay>`, persisted on backend as sorted `"HH:mm"` strings)
  - `days` (`List<int>`, ISO weekdays `1` = Monday through `7` = Sunday)
  - `snoozeMinutes` (`int`, options `5`, `10`, `15`, `30`; default `15`)
  - `isActive` (`bool`)
  - `logs` (`List<MedicationLog>` for adherence timestamps & status: `"taken"`, `"snoozed"`, `"skipped"`)

## 2. Reminder Creation & Management UI
- **`RemindersScreen` (`/reminders`)**: Displays active/paused schedules, upcoming/configured times, weekday badges, recent adherence status (`"Taken at ..."`), inline `"Mark Taken"` and `"Snooze 15m"` quick actions, active switch, and delete control.
- **`AddReminderScreen` (`/reminders/add`)**:
  - Quick-pick chips populated from the user's `profile.medications` (`MedicationItem` wizard entries), or manual entry for medication name & dosage.
  - Multi-time selector using native Flutter time picker (`showTimePicker`) rendered as removable time chips.
  - Weekday selector (`Mon`–`Sun`) plus `"Every Day"` and `"Weekdays"` presets.
  - Snooze duration chips (`5 min`, `10 min`, `15 min`, `30 min`).

## 3. Notification Style & Actions
- High-priority, persistent (`ongoing: true`) local notification channel (`medication_reminders_channel`) scheduled via `flutter_local_notifications` and `timezone`.
- Notification actions:
  - **`Taken`** (`actionId: 'taken'`): records an adherence log via `POST /api/v1/reminders/{id}/log` (`status: 'taken'`, timestamp UTC) and clears the active alert.
  - **`Snooze 15min`** (`actionId: 'snooze'`): records `'snoozed'` log and schedules a one-shot follow-up alert `+snoozeMinutes` later.
