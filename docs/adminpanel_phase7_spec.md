# Admin Panel Phase 7 — System Settings & Feature Flags Spec

## 1. Configurable Settings
| Key | Type | Default | Purpose |
|-----|------|---------|---------|
| `MAINTENANCE_MODE` | `bool` | `false` | Enables graceful maintenance banner / non-emergency throttling |
| `MAX_CONTACTS` | `int` | `5` | Maximum emergency contacts per patient profile |
| `ENABLE_AI_ASSIST` | `bool` | `true` | Enables AI First-Aid Guidance assistant endpoints |
| `ENABLE_LOCATION_SHARING` | `bool` | `true` | Enables live GPS responder/peer location sharing |

## 2. Security & UI
- Every `/api/v1/admin/settings*` endpoint enforces `require_admin_role("SUPER_ADMIN")`.
- Non-`SUPER_ADMIN` roles (`MANAGER`, `VIEWER`, `user`) receive HTTP `403`.
- No secrets, credentials, or tokens are persisted or returned in settings responses.
- Settings UI renders MUI `Switch` toggles for `bool` settings, typed `TextField` inputs for numeric/string values, and requires explicit confirmation via an interactive save confirmation `Dialog`.
