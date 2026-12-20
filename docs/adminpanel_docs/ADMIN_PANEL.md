# Golden Hour — Admin Panel Guide

## 1. Architecture Overview

The **Golden Hour Admin Portal** (`apps/admin-web`) provides operations teams, safety managers, and compliance auditors with centralized control over emergency medical QR telemetry, user RBAC accounts, document/QR moderation, push broadcasts, feature flags, and an immutable audit trail.

- **Frontend (`apps/admin-web`):** React 18, TypeScript, Vite 6, MUI v6 (`@mui/material`, `@mui/x-data-grid`), Zustand v5 (`authStore`, `adminStore`), React Router v6, Axios (`401` token refresh interceptor), Recharts, React Leaflet, `qrcode.react`.
- **Backend (`backend/app/api/v1/admin`):** FastAPI async routers mounted under `/api/v1/admin/*` with HS256 JWT authentication, role guards (`require_admin_role`), PostgreSQL (`SQLAlchemy` async + `Alembic`), and Redis 5-minute analytics caching.
- **Interactive API Docs:** OpenAPI & Swagger UI dedicated to Admin endpoints at `/admin/docs` (`/admin/openapi.json`).

---

## 2. Folder Structure

```text
apps/admin-web/
├── e2e/                    # End-to-end Playwright tests (*.e2e.ts)
├── src/
│   ├── components/         # ProtectedRoute, RequireRole, UserEditModal, PostEditor
│   ├── layouts/            # AdminLayout (AppBar, Tenant Scope switcher, Sidebar)
│   ├── pages/
│   │   ├── AuditLog/       # AuditLogTable + CSV export
│   │   ├── Dashboard/      # Analytics KPIs, Recharts trends, Leaflet heatmap
│   │   ├── Documents/      # DocumentList + DocumentDetail preview/delete
│   │   ├── Forum/          # Community forum moderation
│   │   ├── Notifications/  # NotificationComposer + NotificationHistory
│   │   ├── QR/             # QrManager + QrDetail (SVG + scan history + revoke/regenerate)
│   │   ├── Reports/        # CSV/XLSX compliance exports
│   │   ├── Settings/       # SettingsPanel (SUPER_ADMIN feature flags)
│   │   ├── Tenants/        # Multi-tenant management (SUPER_ADMIN)
│   │   ├── Users/          # DataGrid UserList + UserDetail + UserEditModal
│   │   └── Login.tsx       # Admin sign-in view
│   ├── services/           # apiClient + domain service wrappers
│   ├── store/              # Zustand authStore & adminStore
│   └── theme/              # muiTheme.ts (Golden Hour dark theme)
└── nginx.conf / Dockerfile # Production container (Nginx port 80)
```

---

## 3. Environment Variables

Configure these keys in `.env` (see root `.env.example`):

| Variable | Description | Example / Default |
|----------|-------------|-------------------|
| `VITE_API_URL` | Backend REST API base URL for Vite client | `http://localhost:8000/api/v1` |
| `VITE_ADMIN_BASE_PATH` | Public URL base path (`/` or `/admin`) | `/` |
| `ADMIN_JWT_SECRET` | HS256 signing key (use `openssl rand -hex 32` in prod) | *(required in prod)* |
| `JWT_SECRET_KEY` / `SECRET_KEY` | FastAPI backend JWT secret | *(required in prod)* |
| `DATABASE_URL` / `ADMIN_DATABASE_URL` | PostgreSQL async connection string | `postgresql+asyncpg://...` |
| `REDIS_URL` | Redis URL for analytics cache & rate limiting | `redis://redis:6379/0` |

---

## 4. Setup & Running Locally

### Option A: Local Dev Servers

1. **Backend:**
   ```bash
   cd backend
   alembic upgrade head
   uvicorn app.main:app --reload --port 8000
   ```
   Verify Swagger docs at `http://localhost:8000/admin/docs`.

2. **Admin Web:**
   ```bash
   cd apps/admin-web
   npm ci
   npm run dev
   ```
   Open `http://localhost:3000`.

### Option B: Docker Compose (with optional `/admin` Reverse Proxy)

```bash
cp .env.example .env
docker compose up --build
# Or with Caddy reverse proxy routing /admin -> admin-web:80 and /api -> backend:8000:
docker compose --profile proxy up --build
```

---

## 5. Roles & Permissions

| Role | Access Scope |
|------|--------------|
| `SUPER_ADMIN` | Full platform control: Users, Documents, QR Codes, Notifications, Analytics, Tenants, System Settings, Audit Log, Reports, Forum |
| `MANAGER` | Operational management: Users, Documents, QR Codes, Notifications, Analytics, Audit Log, Reports, Forum |
| `VIEWER` | Read-only auditor access: Analytics Dashboard, Documents, QR Stats, Notification History, Audit Log, Reports |

Unauthenticated requests auto-redirect to `/login`. Expired access tokens automatically trigger `POST /api/v1/admin/auth/refresh` via the Axios response interceptor and retry once before clearing the session.

---

## 6. Usage Guide

1. **Sign In (`/login`):** Authenticate with an admin email/password account (`SUPER_ADMIN`, `MANAGER`, or `VIEWER`).
2. **Analytics Dashboard (`/`):** View KPI summary cards, 30-day SOS alert trend chart, registration bar chart, QR scan location heatmap, and anonymized top scanned UIDs.
3. **User Management (`/users`):** Search/filter users via MUI DataGrid, inspect medical profile summaries/contacts/documents, edit roles or active toggles, or trigger DPDPA soft-deletion.
4. **Documents & QR Codes (`/documents`, `/qr`):** Filter uploaded files across users, preview/download or delete stored blobs, revoke compromised QR codes (`403 QR_DEACTIVATED` on public scans), or regenerate UIDs (`404` on old UID).
5. **Notifications (`/notifications`):** Compose targeted or broadcast FCM + in-app notifications (enforces max 100/hour/admin) and monitor delivery logs.
6. **System Settings (`/settings` — `SUPER_ADMIN` only):** Toggle boolean feature flags (`MAINTENANCE_MODE`, `ENABLE_AI_ASSIST`, `ENABLE_LOCATION_SHARING`) and limits (`MAX_CONTACTS`) with confirmation dialogs.
7. **Audit Log (`/audit`):** Inspect append-only audit logs filterable by date range, action, and admin email, and export filtered CSV snapshots.

---

## 7. Testing & CI/CD

- **Unit, Integration & Accessibility Tests:**
  - Backend: `cd backend && pytest`
  - Frontend: `cd apps/admin-web && npm run lint && npm test && npm run build`
- **End-to-End Playwright Tests** (Chrome + Safari/WebKit, backend mocked):
  ```bash
  cd apps/admin-web
  npx playwright install chromium webkit   # first time only
  npm run e2e                              # builds, serves on :4173, runs the suite
  ```
- **GitHub Actions (`.github/workflows/ci.yml`):** Dedicated `admin-web-lint`, `admin-web-test`, `admin-web-e2e` (Playwright) and `admin-web-build` jobs.
