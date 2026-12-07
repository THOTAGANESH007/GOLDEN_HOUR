# Admin Panel Phase 8 — Audit Log Specification

## 1. Schema (`admin_audit`)
- `id`: UUID primary key
- `admin_id`: UUID referencing `users.id` (`SET NULL`)
- `admin_email`: Admin email snapshot for human-readable filtering
- `action`: Canonical dotted action (`auth.login`, `auth.logout`, `user.update`, `user.soft_delete`, `document.delete`, `qr.revoke`, `qr.regenerate`, `notification.push`, `setting.update`, `tenant.create`, `tenant.update`, `forum.post_edit`, `forum.post_delete`, `forum.user_ban`, `forum.user_unban`)
- `resource_type` / `resource_id`: Affected resource type and identifier
- `details`: JSON metadata payload
- `ip_address`, `user_agent`: Originating client metadata
- `created_at`: UTC timestamp

## 2. Immutability & Access Control
- Audit records are **append-only**: `/api/v1/admin/audit` exposes only `GET /api/v1/admin/audit` and `GET /api/v1/admin/audit/export?format=csv` (zero `POST`/`PUT`/`PATCH`/`DELETE` routes).
- Accessible to `SUPER_ADMIN`, `MANAGER`, and `VIEWER`.

## 3. UI Features
- Filterable by date range (`start_date`..`end_date`), action selector, and admin email/user filter.
- Paginated table displaying timestamp, admin, action chip, resource, IP address, and details JSON summary.
- `"Export CSV"` action downloads filtered audit entries as `golden_hour_audit_log.csv`.
