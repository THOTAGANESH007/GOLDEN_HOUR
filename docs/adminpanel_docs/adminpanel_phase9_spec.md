# Admin Panel Phase 9 — CI & Deployment Specification

## 1. GitHub Actions CI Jobs (`.github/workflows/ci.yml`)
- `admin-web-lint`: Installs deps (`npm ci`) and runs ESLint (`npm run lint`).
- `admin-web-test`: Runs Vitest + Testing Library + `axe-core` accessibility suite (`npm test`).
- `admin-web-build`: Depends on `admin-web-lint` & `admin-web-test`, compiles TypeScript + Vite (`npm run build`), and uploads `apps/admin-web/dist/` as the `admin-web-dist` artifact.
- `admin-web-docker`: Depends on `admin-web-lint` & `admin-web-test`, builds the multi-stage Nginx Docker image (`apps/admin-web/Dockerfile`) and pushes to GHCR (`ghcr.io/<repo>/admin-web`) on non-PR events.

## 2. Deployment & Reverse Proxy Target
- **Container Runtime:** Multi-stage `node:20-alpine` builder → `nginx:1.27-alpine` listening on port `80`, published on host port `3000` (`3000:80` in `docker-compose.yml`).
- **Reverse Proxy:** Edge Caddy (`deploy/Caddyfile`) & Nginx (`deploy/nginx-proxy.conf`) configurations route `/admin` traffic to `admin-web:80` and `/api` + `/health` traffic to `backend:8000`.
- **Environment:** `.env.example` includes `ADMIN_JWT_SECRET`, `ADMIN_DATABASE_URL`, `VITE_API_URL`, and `VITE_ADMIN_BASE_PATH`.
