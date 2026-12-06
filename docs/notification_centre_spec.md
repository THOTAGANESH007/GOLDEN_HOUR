# Phase 17 — In-App Notification Centre Design Specification

## 1. Notification Categories
- `sos_alert`: Active SOS panic alerts and emergency escalation notices → navigates to `/sos-active`
- `scan_event`: Physical QR emergency scan alerts → navigates to `/scan-history`
- `medication_reminder`: Pill schedule & snooze/adherence prompts → navigates to `/reminders`
- `system_update`: App & security notices → navigates to `/settings`
- `profile_nudge`: Profile readiness & staleness reminders → navigates to `/profile/wizard`

## 2. Backend Storage & API
- PostgreSQL table `in_app_notifications` (`id`, `tenant_id`, `user_id`, `type`, `title`, `body`, `data`, `read`, `created_at`).
- Endpoints:
  - `GET /api/v1/notifications/inbox?page=&unread_only=` (sorted descending by `created_at`, returns `unread_count` + pagination metadata)
  - `PATCH /api/v1/notifications/inbox/{id}/read` (marks a single notification as read)
  - `POST /api/v1/notifications/inbox/read-all` (marks all user notifications read)
- Integrated with `POST /api/v1/notifications/push` so every dispatched push notification persists an in-app inbox record.

## 3. Flutter UI & Offline Storage
- **`NotificationCentreScreen` (`/notifications/inbox`)**:
  - Chronological list with category-specific icons/colors and clear unread vs read styling.
  - Pull-to-refresh + infinite scroll pagination (`ScrollController`).
  - Swipe-to-dismiss (`Dismissible`) triggers mark-as-read cleanly.
  - Tap handler navigates to the target feature screen based on `type`.
- **AppBar Bell Badge**: Shows unread notification count badge on `ProfileHomeScreen` AppBar (`Key('inbox_unread_badge')`).
- **Offline SQLite Cache (`sqflite`)**: Persists latest inbox items locally in `in_app_notifications` SQLite table so the inbox remains readable offline.
