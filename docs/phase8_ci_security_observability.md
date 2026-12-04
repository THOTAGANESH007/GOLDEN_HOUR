# Phase 8 — Continuous Improvement Audit & Runbook

## 1. Performance Optimization Summary
- **Flutter Widget Rebuilds & Memory:**
  - Switched `ProfileHomeScreen` from watching full `profileNotifierProvider` / `authNotifierProvider` state objects to granular `.select(...)` selectors (`profile`, `completion`, `contacts`, `isLoading`, `phone`), cutting unnecessary rebuilds on unrelated state mutations.
  - Added bounded decode dimensions (`cacheWidth`, `cacheHeight`) on `app_icon.png` across `SplashScreen` (`176x176`) and `ProfileHomeScreen` (`56x56`), plus `LazyAssetLoader` (`lib/core/utils/lazy_asset_loader.dart`) for bounded on-demand guide/image asset caching.
  - Automated benchmarks in `apps/mobile/test/performance_benchmark_test.dart` enforce sub-second cold screen render and PDF report generation targets in CI.
- **Admin Web Code Splitting:**
  - `apps/admin-web/src/App.tsx` lazily loads `ForumThreadList`, `ForumThreadDetail`, `TenantList`, `TenantCreate`, `TenantDetail`, and `ReportGenerator` via `React.lazy()` + `<Suspense>`, reducing initial bundle payload cleanly across separate Vite chunks.

## 2. Security Audit & Key Rotation Policy
- **Bandit SAST (`backend/app`):** 0 HIGH, 0 MEDIUM severity findings across 6,044+ lines (`bandit -r app/ -ll`).
- **Dependency Audits:** `pip-audit` (Python backend), `npm audit --audit-level=high` (`admin-web` & `responder-web`), and `flutter pub outdated` wired into CI (`security` job).
- **Secret Scanning:** Gitleaks workflow step + `.gitleaks.toml` prevent accidental credential commits.
- **API Key & Secret Rotation Schedule (90-day cadence):**
  1. `SECRET_KEY` / JWT signing key (staged dual-key rotation or session re-login).
  2. `GEMINI_API_KEY`, `RESEND_API_KEY`, `WHATSAPP_ACCESS_TOKEN`, `SUPABASE_SERVICE_KEY`, `SENTRY_DSN` (rotate via Railway/Render/Cloudflare secrets UI every 90 days or immediately on team changes).

## 3. Continuous Accessibility Audit
- **Flutter:** `apps/mobile/test/accessibility_test.dart` verifies 48dp minimum touch targets, semantic labels, and accessible high-contrast palettes in CI.
- **Admin Web:** `apps/admin-web/src/a11y.test.tsx` executes `axe-core` WCAG automated checks on `App`, `TenantList`, and `ReportGenerator`.
- **Quarterly Manual Audit Checklist:** VoiceOver (iOS) / TalkBack (Android) screen-reader walk-through of Emergency QR, SOS/ICE summary, and Admin Web keyboard tab-order check logged quarterly.

## 4. Observability & Sentry Alerting
- **Structured JSON Logging (`backend/app/core/observability.py`):** Emits single-line JSON logs (`timestamp`, `level`, `logger`, `message`, `tenant_id`, `admin_action`, `admin_area`, `status_code`).
- **Custom Admin Sentry Tags:** `AdminObservabilityMiddleware` and `tag_admin_action()` tag `/api/v1/admin/*` traffic with `admin.area`, `admin.action`, `admin.endpoint`, and `tenant.id`.
- **Flutter Release Tracking:** `apps/mobile/lib/main.dart` sets `options.release` & `options.dist` from `PackageInfo.fromPlatform()`.
- **Sentry Alert Rules (Configured in Sentry Project):**
  - *Error Rate Spike Alert:* Trigger Slack/Email alert when HTTP 5xx or unhandled exception count exceeds 10 events / 5 min or error rate > 2%.
  - *Admin Fault Alert:* Filter `tags[admin.area]:*` at `level:error` for immediate high-priority ops notification.

