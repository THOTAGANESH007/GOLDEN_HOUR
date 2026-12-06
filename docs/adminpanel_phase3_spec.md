# Admin Panel Phase 3 — User Management Specification

## 1. User List Wireframe
- Summary KPI header cards: Total Users, Active Users, New This Week.
- Toolbar: search input (matches email, phone, or profile `full_name`), role filter dropdown (`ALL`, `USER`, `VIEWER`, `MANAGER`, `SUPER_ADMIN`, `TENANT_ADMIN`, `MODERATOR`), status filter (`all`, `active`, `inactive`).
- MUI `DataGrid`: columns for Name / Email / Phone, Role chip, Status pill (`Active` / `Inactive` / `Deleted`), Joined date, Actions (`View`, `Edit`, `Deactivate/Delete`). Server-synced pagination & sorting.

## 2. User Edit Modal Wireframe
- MUI `Dialog` displaying target user's email/phone:
  - Role `Select` (`USER`, `VIEWER`, `MANAGER`, `TENANT_ADMIN`, `MODERATOR`, `SUPER_ADMIN`)
  - Account Active `Switch` toggle (`is_active`)
  - Save / Cancel action buttons calling `PATCH /api/v1/admin/users/{id}`.

## 3. API Contract (`/api/v1/admin/users`)
Access restricted via `require_admin_role("SUPER_ADMIN", "MANAGER")` (or `"VIEWER"` excluded -> `403 Forbidden`).
- `GET /api/v1/admin/users/stats` -> `{ total_users, active_users, new_this_week, soft_deleted_users }`
- `GET /api/v1/admin/users?page=1&page_size=20&search=&role=&is_active=&include_deleted=false` -> paginated `{ items, total, page, page_size }`
- `GET /api/v1/admin/users/{id}` -> full user detail with `profile`, `emergency_contacts`, `documents`
- `PATCH /api/v1/admin/users/{id}` -> updates `role` and/or `is_active`
- `DELETE /api/v1/admin/users/{id}` -> DPDPA soft-delete (`is_active=False`, `deleted_at=now()`, `refresh_token_hash=None`, pseudonymized PII fields optional on purge while keeping audit record)
