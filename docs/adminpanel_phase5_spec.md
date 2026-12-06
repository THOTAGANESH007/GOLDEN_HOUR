# Admin Panel Phase 5 — Notification Engine Specification

## 1. Notification Composer UI
- **Fields:**
  - `Title` (required, 1–200 chars)
  - `Body` (required, 1–2000 chars)
  - `Category` (`system_update`, `safety_tip`, `emergency_sos`, `radar_alert`, `profile_nudge`)
  - `Recipients`: multi-select specific user IDs OR `Broadcast to All Active Users` toggle.
- Client-side + server-side validation ensures title, body, and at least one target are provided.

## 2. Delivery Log & Audit Schema
- `admin_notifications` table: `id`, `admin_id`, `tenant_id`, `title`, `body`, `category`, `recipient_user_ids` (JSON), `broadcast_all`, `target_count`, `sent_count`, `failed_count`, `delivery_status` (`sent` | `partial` | `failed`), `created_at`.
- `admin_audit` table: `id`, `admin_id`, `admin_email`, `action` (`notification.push`), `resource_type`, `resource_id`, `details` (JSON), `created_at`.

## 3. Rate Limits
- Enforces **max 100 notification dispatches per hour per admin** (`429 Too Many Requests` with reset window guidance).
