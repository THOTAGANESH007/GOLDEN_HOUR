# Admin Panel Phase 10 — Documentation & E2E Testing Spec

## 1. Documentation Outline (`docs/ADMIN_PANEL.md`)
- Architecture Overview & Component Diagram (`admin-web` + FastAPI `/api/v1/admin/*` + Postgres + Redis)
- Local & Docker Setup Instructions
- Environment Variables Matrix
- Roles & Permissions Reference (`SUPER_ADMIN`, `MANAGER`, `VIEWER`)
- Feature Usage Walkthrough (Analytics, Users, Documents, QR Codes, Notifications, Settings, Audit Log, Reports, Tenants, Forum)
- Testing, Accessibility & CI/CD Pipeline

## 2. Backend Swagger Auto-Docs (`/admin/docs`)
- Exposes dedicated Swagger UI at `/admin/docs` backed by filtered Admin OpenAPI schema at `/admin/openapi.json`.

## 3. Cypress E2E Test Suite (`apps/admin-web/cypress/e2e/`)
1. `admin_login.cy.ts`: Invalid credentials `401` error handling -> valid admin login -> redirect to Dashboard.
2. `user_management.cy.ts`: User list -> open Edit modal -> change role / toggle status -> save -> verify updated row.
3. `notifications.cy.ts`: Compose push notification -> select recipient -> submit -> verify delivery history row.
4. `audit_log.cy.ts`: Perform QR revoke action -> navigate to Audit Log -> filter & verify `qr.revoke` entry renders.
