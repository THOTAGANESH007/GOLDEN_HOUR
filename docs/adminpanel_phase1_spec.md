# Admin Panel Phase 1 — Project Setup & Scaffolding Spec

## 1. Folder Structure (`apps/admin-web/src`)
- `src/layouts/` — Persistent MUI `AdminLayout` shell (AppBar, tenant switcher, sidebar navigation, main outlet, footer).
- `src/pages/` — Feature routes (`Dashboard/`, `Forum/`, `Tenants/`, `Reports/`).
- `src/components/` — Reusable UI building blocks (e.g., `PostEditor`).
- `src/services/` — HTTP clients (`apiClient.ts`, `reportService.ts`).
- `src/store/` — Zustand global state stores (`adminStore.ts`).
- `src/theme/` — Custom MUI theme (`muiTheme.ts`) matching Golden Hour dark emergency branding.

## 2. Architecture Decisions
- **UI Library:** MUI v6 (`@mui/material`, `@emotion/react`, `@emotion/styled`, `@mui/icons-material`) for accessible, high-contrast components and responsive drawers.
- **State Management:** Zustand v5 (`useAdminStore`) for backend health telemetry, active tenant scope, RBAC role view state, and sidebar state.
- **Routing:** `react-router-dom` v6 with `BrowserRouter` in `src/main.tsx` and lazy-loaded route modules (`/`, `/forum`, `/tenants`, `/reports`).
- **Visualization & Mapping:** `recharts` for telemetry charts and `react-leaflet` + `leaflet` for emergency scan/incident geospatial maps in upcoming phases.
- **Dev & Build Tooling:** Vite proxy (`/api`, `/admin`, `/health` -> `http://localhost:8000`), ESLint 9 flat config + Prettier, multi-stage `node:20-alpine` -> `nginx:1.27-alpine` Dockerfile.
