# Admin Panel Phase 2 — Authentication & RBAC Specification

## 1. Admin Roles
- `SUPER_ADMIN`: Full platform control across all tenants, users, roles, system settings, and audit logs.
- `MANAGER`: Operational administrator for user management, document/QR moderation, push notifications, and reports.
- `VIEWER`: Read-only access to dashboards, analytics, user summaries, and audit logs.

## 2. JWT Claims (`access` token)
```json
{
  "sub": "<uuid>",
  "user_id": "<uuid>",
  "email": "admin@goldenhr.in",
  "role": "SUPER_ADMIN",
  "tenant_id": null,
  "type": "access",
  "iat": 1796581200,
  "exp": 1796583000
}
```

## 3. Permission Matrix
| Endpoint / Capability | `SUPER_ADMIN` | `MANAGER` | `VIEWER` |
|-----------------------|---------------|-----------|----------|
| `POST /api/v1/admin/auth/login` | Yes | Yes | Yes |
| `POST /api/v1/admin/auth/refresh` | Yes | Yes | Yes |
| `POST /api/v1/admin/auth/logout` | Yes | Yes | Yes |
| Analytics Dashboard / Read Metrics | Yes | Yes | Yes |
| Audit Logs Read (`GET`) | Yes | Yes | Yes |
| Users Read / List | Yes | Yes | Yes |
| Users Edit / Notifications / QR / Reports | Yes | Yes | No (`403`) |
| Tenants CRUD / Roles / Settings Write | Yes | No (`403`) | No (`403`) |

## 4. Login UI Mockup (MUI Dark Card)
- Centered MUI `Paper` / `Card` over `#0B1120` backdrop:
  - Golden Hour `GH` badge + `"Admin Sign In"` heading
  - Email input (`type="email"`, validation)
  - Password input (`type="password"`, toggle visibility)
  - Alert banner for `401` / `403` / network errors
  - Primary red `#DC2626` `"Sign In"` submit button with loading spinner
  - Auto-redirect unauthenticated routes via `<ProtectedRoute>` and role gating via `<RequireRole>`.
