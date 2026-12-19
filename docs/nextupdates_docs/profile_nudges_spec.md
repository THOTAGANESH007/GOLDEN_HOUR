# Phase 18 — Profile Completion Nudges & Periodic Reminders Design Specification

## 1. Nudge Triggers & Cooldown Policy
- **Global Cooldown**: Minimum **7 days** between nudge notifications (`profile.last_nudge_at`) to ensure reminders remain friendly and never spammy.
- **Trigger Rules** (evaluated daily by Celery Beat at 9:00 AM IST (`timezone="Asia/Kolkata"` in `celery_app.py`)):
  1. **Incomplete Profile (`score < 80%`)**: Sent when readiness score is under 80% and `last_nudge_at` is unset or `>= 7 days` old.
  2. **90-Day Staleness Check (`"Is your info up to date?"`)**: Sent when `profile.updated_at` (including medications/allergies/contacts) is `>= 90 days` old.
  3. **30-Day Re-engagement**: Sent when `user.updated_at` is `>= 30 days` old.

## 2. Backend Implementation
- `profiles.last_nudge_at` (`DateTime(timezone=True)`, nullable) via Alembic migration `0013_add_last_nudge_at`.
- `backend/app/tasks/nudge_tasks.py`: Celery task `send_daily_profile_nudges` + `evaluate_and_send_nudges` service helper that sends FCM pushes (`type='profile_nudge'`, `route='/profile/edit'`) and creates in-app inbox notifications.
- Registered in `backend/app/tasks/celery_app.py` `beat_schedule` (`crontab(hour=9, minute=0)`, India time).

## 3. Flutter UI & Deep Linking
- **In-App Completion Banner (`ProfileHomeScreen`)**:
  - Visible whenever `completion.score < 80` and not dismissed within the last 7 days.
  - Message: `"Complete your profile to help responders save your life"` with **Complete Profile** (`/profile/edit`) and **Later** (sets 7-day cooldown in `SharedPreferences`) actions.
- **Push & Inbox Deep Link**: Tapping a `profile_nudge` notification navigates directly to `/profile/edit`.
