# Enterprise Multi-Tenant Mode Architecture (Phase 6)

## 1. Tenant Isolation Model
- **Shared Database, Shared Schema (`tenant_id` column):**
  - Core identity and clinical/telemetry tables (`users`, `profiles`, `documents`, `scan_events`) carry a nullable, indexed `tenant_id` UUID foreign key referencing `tenants.id` (`ON DELETE SET NULL`).
  - Nullable `tenant_id` preserves backwards compatibility for existing standalone B2C consumer users while enforcing strict tenant scoping whenever a user or request belongs to an enterprise tenant.
- **Automatic Query Filtering:**
  - `TenantMiddleware` resolves the active tenant per request into `current_tenant_id_ctx` (`ContextVar`).
  - A SQLAlchemy `Session` `do_orm_execute` event listener (`with_loader_criteria`) automatically appends `.tenant_id == current_tenant_id` to `SELECT` queries targeting `User`, `Profile`, `Document`, and `ScanEvent`.
  - `get_current_user` sets `tenant_id` from the JWT `tenant_id` claim / `User.tenant_id` and rejects cross-tenant requests (returns `403 Forbidden`) if a non-`SUPER_ADMIN` user tries to access another tenant's subdomain/header.
  - Platform `SUPER_ADMIN` endpoints (`GET/POST/PATCH /api/v1/admin/tenants`) explicitly opt out via `.execution_options(bypass_tenant_filter=True)`.

## 2. Routing Strategy
- **Primary (Sub-domain):** `https://<tenant-slug>.goldenhour.com` parsed by `TenantMiddleware` from the `Host` header (ignoring apex `goldenhour.com`, `www`, `api`, `localhost`, and IP addresses).
- **Header & Path Fallback (API / Mobile / Admin Switcher):**
  - `X-Tenant-ID` (UUID or slug) / `X-Tenant-Domain` header overrides when authorized, enabling Admin Portal tenant context switching and mobile client header routing.
  - `/tenant/<domain>/...` path prefix resolution supported by `extract_tenant_identifier`.

## 3. Tenant Onboarding Flow
1. `SUPER_ADMIN` creates a tenant via `POST /api/v1/admin/tenants` (`name`, `domain`, optional `admin_email` or `admin_user_id`).
2. Backend provisions `tenants` row with `status = "active"`, binds any specified admin user to `user.tenant_id = tenant.id`, and grants `role = "admin"`.
3. Users signing in under that tenant receive JWT access tokens containing `"tenant_id": "<uuid>"`.

## 4. Admin Portal Wireframe
- **Header:** Brand mark + Backend health pill + **Tenant Context Switcher** (`All Tenants` / individual tenants) + DPDPA compliance badge.
- **Sidebar:** `Dashboard`, `Forum`, and `Tenants` (`SUPER_ADMIN`-only visibility).
- **Tenants Views:**
  - `TenantList.tsx`: Searchable table with Tenant Name, Domain, Status badge (`active` / `suspended`), User Count, and `+ New Tenant` CTA.
  - `TenantCreate.tsx`: Form with Organization Name, Domain Slug preview (`<slug>.goldenhour.com`), Initial Status, and Optional Admin Email.
  - `TenantDetail.tsx`: Editable status/name/domain settings + Assigned Tenant Admins list & assignment action.

