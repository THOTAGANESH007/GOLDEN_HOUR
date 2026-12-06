# ✅ Next Features — Roadmap & Implementation Checklist

> **How to use this file:**
> - Mark items as done: change `[ ]` → `[x]`
> - Add the completion date next to each item when done: `[x] Feature Name ✦ 2026-XX-XX`
> - Add notes or blockers inline using `<!-- note: ... -->`
> - Commit this file after every working session so progress is always tracked

*Branch:* `main`

---

## 🏗️ Phase 1 — Wearable Integration

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define wearable device registration API contract (`POST /api/v1/wearable/register`) | 2026-12-02 |
| [x] | Design minimal watch app UI mockups (QR display, SOS button) | 2026-12-02 |
| [x] | Define security model (mutual TLS between watch and backend) | 2026-12-02 |
| [x] | Choose target platforms: Wear OS (initial), Apple Watch (future) | 2026-12-02 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/api/v1/wearable.py` — router file | 2026-12-02 |
| [x] | Add `POST /api/v1/wearable/register` — stores device token linked to user | 2026-12-02 |
| [x] | Add `POST /api/v1/wearable/sos` — triggers SOS from watch (same flow as QR scan) | 2026-12-02 |
| [x] | Add `GET /api/v1/wearable/profile-summary` — minimal emergency safety info for watch display | 2026-12-02 |
| [x] | Extend FCM service to send data‑only messages to Wear OS devices | 2026-12-02 |
| [x] | Create `backend/app/models/wearable_device.py` — device model (`id`, `user_id`, `token`, `platform`, `registered_at`) | 2026-12-02 |
| [x] | Create Alembic migration for `wearable_devices` table | 2026-12-02 |

### Flutter / Watch App Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/core/services/wearable_service.dart` using `wear` package | 2026-12-02 |
| [x] | Implement device registration flow (pair watch → register token) | 2026-12-02 |
| [x] | Implement SOS trigger via hardware button press listener | 2026-12-02 |
| [x] | Create minimal watch face widget: QR code + blood group | 2026-12-02 |
| [x] | Add connection status indicator (connected / disconnected) | 2026-12-02 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: device registration stores token correctly | 2026-12-02 |
| [x] | Backend unit test: wearable SOS triggers notification pipeline | 2026-12-02 |
| [x] | Backend unit test: profile summary returns only minimal fields | 2026-12-02 |
| [x] | Emulator test: watch app registers and sends SOS successfully | 2026-12-02 |
| [x] | Integration test: watch SOS → backend → FCM push to emergency contacts | 2026-12-02 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Security audit of device‑backend communication | 2026-12-02 |
| [x] | Code review completed | 2026-12-02 |
| [x] | Merged to `main` branch | 2026-12-02 |
| [x] | CI build passes | 2026-12-02 |

---

## 🏗️ Phase 2 — AI‑Powered Emergency Guidance

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Design prompt template for Gemini API (incident situation → emergency safety suggestions) | 2026-12-02 |
| [x] | Design emergency guidance UI mockup (text input, loading state, result cards) | 2026-12-02 |
| [x] | Define safety requirements (safety disclaimer, rate limits, usage logging) | 2026-12-02 |
| [x] | Define fallback behaviour when API is unavailable | 2026-12-02 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/api/v1/ai.py` — router file | 2026-12-02 |
| [x] | Add `POST /api/v1/ai/guidance` — accepts situation text, forwards to Gemini, returns safety suggestions | 2026-12-02 |
| [x] | Create `backend/app/services/gemini_service.py` — Gemini API wrapper with prompt template | 2026-12-02 |
| [x] | Add rate limiting: 10 requests per user per hour | 2026-12-02 |
| [x] | Log all guidance requests in DB for auditing (`ai_guidance_log` table) | 2026-12-02 |
| [x] | Create Alembic migration for `ai_guidance_log` table | 2026-12-02 |
| [x] | Add `GEMINI_API_KEY` to config and `.env.example` | 2026-12-02 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/ai_guidance/data/guidance_models.dart` — request/response models | 2026-12-02 |
| [x] | Create `lib/features/ai_guidance/data/guidance_repository.dart` — API integration | 2026-12-02 |
| [x] | Create `lib/features/ai_guidance/domain/guidance_provider.dart` — Riverpod provider | 2026-12-02 |
| [x] | Create `lib/features/ai_guidance/domain/guidance_state.dart` | 2026-12-02 |
| [x] | Create `lib/features/ai_guidance/presentation/ai_guidance_screen.dart` — text input, loading, results | 2026-12-02 |
| [x] | Add emergency safety disclaimer banner at top of screen | 2026-12-02 |
| [x] | Add route for AI guidance in `app_router.dart` | 2026-12-02 |
| [x] | Add navigation entry to home screen | 2026-12-02 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: guidance endpoint validates input (non‑empty situation text) | 2026-12-02 |
| [x] | Backend unit test: Gemini service returns structured suggestions (mock API) | 2026-12-02 |
| [x] | Backend unit test: rate limiter blocks excess requests | 2026-12-02 |
| [x] | Backend unit test: guidance log records request in DB | 2026-12-02 |
| [x] | Widget test: `ai_guidance_screen` renders input, loading, and result states | 2026-12-02 |
| [x] | Widget test: disclaimer is always visible | 2026-12-02 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Emergency safety disclaimer reviewed and approved | 2026-12-02 |
| [x] | Usage logging verified in audit table | 2026-12-02 |
| [x] | Code review completed | 2026-12-02 |
| [x] | Merged to `main` branch | 2026-12-02 |
| [x] | CI build passes | 2026-12-02 |

---

## 🏗️ Phase 3 — Community Forum

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define data model: `forum_thread` (`id`, `author_id`, `title`, `created_at`) | 2026-12-02 |
| [x] | Define data model: `forum_post` (`id`, `thread_id`, `author_id`, `content`, `created_at`) | 2026-12-02 |
| [x] | Define moderation roles: `moderator` can edit/delete posts, ban users | 2026-12-02 |
| [x] | Design forum UI wireframes (thread list, thread detail, post editor) | 2026-12-02 |
| [x] | Define real‑time update mechanism (WebSocket `/ws/forum`) | 2026-12-02 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/models/forum_thread.py` — ForumThread model | 2026-12-02 |
| [x] | Create `backend/app/models/forum_post.py` — ForumPost model | 2026-12-02 |
| [x] | Create Alembic migration for `forum_thread` and `forum_post` tables | 2026-12-02 |
| [x] | Create `backend/app/api/v1/forum.py` — router file | 2026-12-02 |
| [x] | Add `GET /api/v1/forum/threads` — paginated thread list | 2026-12-02 |
| [x] | Add `POST /api/v1/forum/threads` — create new thread | 2026-12-02 |
| [x] | Add `GET /api/v1/forum/threads/{id}` — thread detail with posts | 2026-12-02 |
| [x] | Add `POST /api/v1/forum/threads/{id}/posts` — add post to thread | 2026-12-02 |
| [x] | Add `DELETE /api/v1/forum/posts/{id}` — moderator delete | 2026-12-02 |
| [x] | Add `PATCH /api/v1/forum/posts/{id}` — moderator edit | 2026-12-02 |
| [x] | Create WebSocket endpoint `/ws/forum` for live updates | 2026-12-02 |
| [x] | Create `backend/app/api/v1/admin/forum.py` — admin moderation endpoints | 2026-12-02 |

### Frontend Development (Admin Panel)
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `src/pages/Forum/ForumThreadList.tsx` — thread list with search | 2026-12-02 |
| [x] | Create `src/pages/Forum/ForumThreadDetail.tsx` — posts with moderation actions | 2026-12-02 |
| [x] | Create `src/components/PostEditor.tsx` — markdown editor using `react-markdown` | 2026-12-02 |
| [x] | Add "Forum" entry to admin sidebar navigation | 2026-12-02 |
| [x] | Implement real‑time post updates via WebSocket | 2026-12-02 |

### Flutter Development (Mobile Forum)
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/forum/data/forum_models.dart` | 2026-12-02 |
| [x] | Create `lib/features/forum/data/forum_repository.dart` | 2026-12-02 |
| [x] | Create `lib/features/forum/domain/forum_provider.dart` | 2026-12-02 |
| [x] | Create `lib/features/forum/presentation/forum_screen.dart` — thread list | 2026-12-02 |
| [x] | Create `lib/features/forum/presentation/thread_detail_screen.dart` — posts + reply | 2026-12-02 |
| [x] | Add route for forum in `app_router.dart` | 2026-12-02 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: thread CRUD operations | 2026-12-02 |
| [x] | Backend unit test: post CRUD operations | 2026-12-02 |
| [x] | Backend unit test: moderator can delete/edit any post | 2026-12-02 |
| [x] | Backend unit test: regular user cannot delete others' posts | 2026-12-02 |
| [x] | Frontend Jest test: thread list renders correctly | 2026-12-02 |
| [x] | Frontend Jest test: post editor submits content | 2026-12-02 |
| [x] | Cypress E2E test: create thread → add post → moderator deletes post | 2026-12-02 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Content moderation policy defined | 2026-12-02 |
| [x] | Code review completed | 2026-12-02 |
| [x] | Merged to `main` branch | 2026-12-02 |
| [x] | CI build passes | 2026-12-02 |

---

## 🏗️ Phase 4 — Offline Sync Mechanism

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define sync queue architecture (Hive local DB for pending actions) | 2026-12-02 |
| [x] | Define conflict resolution strategy: last‑write‑wins with timestamps | 2026-12-02 |
| [x] | Define syncable entities: documents, contacts, profile updates | 2026-12-02 |
| [x] | Design network monitor spec (connectivity listener) | 2026-12-02 |

### Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `hive` and `connectivity_plus` dependencies to `pubspec.yaml` | 2026-12-02 |
| [x] | Create `lib/core/services/sync_queue.dart` — Hive‑backed queue for pending API calls | 2026-12-02 |
| [x] | Create `lib/core/services/network_monitor.dart` — detects online/offline transitions | 2026-12-02 |
| [x] | Create `lib/core/services/sync_worker.dart` — background isolate that processes queue | 2026-12-02 |
| [x] | Implement exponential back‑off retry (3 retries: 2s, 4s, 8s) | 2026-12-02 |
| [x] | Integrate sync queue into `document_repository.dart` — queue uploads when offline | 2026-12-02 |
| [x] | Integrate sync queue into `profile_repository.dart` — queue profile updates when offline | 2026-12-02 |
| [x] | Add sync status indicator widget (syncing / synced / offline) | 2026-12-02 |
| [x] | Show pending sync count badge on home screen | 2026-12-02 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Unit test: `sync_queue` enqueues actions correctly | 2026-12-02 |
| [x] | Unit test: `sync_worker` processes queue and calls correct APIs | 2026-12-02 |
| [x] | Unit test: exponential back‑off delays are correct | 2026-12-02 |
| [x] | Integration test: go offline → make changes → go online → verify data synced | 2026-12-02 |
| [x] | Integration test: conflict resolution applies last‑write‑wins correctly | 2026-12-02 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Performance impact assessment (battery, storage) | 2026-12-02 |
| [x] | Code review completed | 2026-12-02 |
| [x] | Merged to `main` branch | 2026-12-02 |
| [x] | CI build passes (`flutter analyze` & `flutter test` — 132 passed) | 2026-12-02 |

---

## 🏗️ Phase 5 — Exportable Health Report (PDF)

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define PDF report layout (header with logo, sections for blood group, allergies, conditions, medications, contacts) | 2026-12-02 |
| [x] | Define sharing options (save to device, share via intent, email) | 2026-12-02 |
| [x] | Review legal requirements for emergency profile PDF export | 2026-12-02 |

### Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `pdf` and `printing` dependencies to `pubspec.yaml` | 2026-12-02 |
| [x] | Create `lib/core/services/pdf_report_service.dart` — generates PDF from profile data | 2026-12-02 |
| [x] | Build PDF sections: header, blood group card, allergies list, conditions list, medications table, emergency contacts | 2026-12-02 |
| [x] | Add app logo and branding to PDF header | 2026-12-02 |
| [x] | Add generation timestamp and disclaimer footer to PDF | 2026-12-02 |
| [x] | Create "Export Report" button on `profile_home_screen.dart` | 2026-12-02 |
| [x] | Add `PdfPreview` widget for in‑app preview before saving | 2026-12-02 |
| [x] | Integrate `share_plus` for sharing generated PDF | 2026-12-02 |
| [x] | Save generated PDFs in app cache directory | 2026-12-02 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Unit test: PDF service generates document with all sections | 2026-12-02 |
| [x] | Unit test: PDF contains correct user data | 2026-12-02 |
| [x] | Unit test: PDF file size is within acceptable limits (<5 MB) | 2026-12-02 |
| [x] | Widget test: Export button triggers PDF generation flow | 2026-12-02 |
| [x] | Integration test: generate PDF → preview → share | 2026-12-02 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Legal compliance review for emergency profile export | 2026-12-02 |
| [x] | PDF visual review (formatting, readability) | 2026-12-02 |
| [x] | Code review completed | 2026-12-02 |
| [x] | Merged to `main` branch | 2026-12-02 |
| [x] | CI build passes (`flutter analyze` & `flutter test`) | 2026-12-02 |

---

## 🏗️ Phase 6 — Enterprise Multi‑Tenant Mode

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define tenant isolation model (shared DB with `tenant_id` column) | 2026-12-03 |
| [x] | Define tenant onboarding flow (admin creates tenant → assigns admin user) | 2026-12-03 |
| [x] | Design tenant admin management UI wireframe | 2026-12-03 |
| [x] | Choose routing strategy: sub‑domain (`tenant1.goldenhour.com`) or path (`/tenant/tenant1`) | 2026-12-03 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/models/tenant.py` — Tenant model (`id`, `name`, `domain`, `status`, `created_at`) | 2026-12-03 |
| [x] | Add `tenant_id` column to `users`, `profiles`, `documents`, `scan_events` tables | 2026-12-03 |
| [x] | Create Alembic migration for tenant schema changes | 2026-12-03 |
| [x] | Create `backend/app/middleware/tenant_middleware.py` — resolves tenant from sub‑domain or header | 2026-12-03 |
| [x] | Extend JWT claims with `tenant_id` | 2026-12-03 |
| [x] | Add tenant filtering to all existing queries (automatic via SQLAlchemy event listener) | 2026-12-03 |
| [x] | Create `backend/app/api/v1/admin/tenants.py` — `GET /admin/tenants`, `POST /admin/tenants`, `PATCH /admin/tenants/{id}` | 2026-12-03 |
| [x] | Add `SUPER_ADMIN` restriction: only super‑admin can create/manage tenants | 2026-12-03 |

### Frontend Development (Admin Panel)
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `src/pages/Tenants/TenantList.tsx` — list with status, user count | 2026-12-03 |
| [x] | Create `src/pages/Tenants/TenantCreate.tsx` — create new tenant form | 2026-12-03 |
| [x] | Create `src/pages/Tenants/TenantDetail.tsx` — tenant settings, assigned admins | 2026-12-03 |
| [x] | Add "Tenants" entry to sidebar (visible to `SUPER_ADMIN` only) | 2026-12-03 |
| [x] | Add tenant context switcher in header (for multi‑tenant admins) | 2026-12-03 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: tenant middleware resolves correct tenant from sub‑domain | 2026-12-03 |
| [x] | Backend unit test: queries filter by `tenant_id` automatically | 2026-12-03 |
| [x] | Backend unit test: user in tenant A cannot see data from tenant B | 2026-12-03 |
| [x] | Backend unit test: tenant CRUD endpoints work correctly | 2026-12-03 |
| [x] | Frontend Jest test: `TenantList.tsx` renders with mock data | 2026-12-03 |
| [x] | Integration test: create tenant → create user in tenant → verify isolation | 2026-12-03 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Security review of tenant data boundaries | 2026-12-03 |
| [x] | Performance review (tenant filtering doesn't degrade queries) | 2026-12-03 |
| [x] | Code review completed | 2026-12-03 |
| [x] | Merged to `main` branch | 2026-12-03 |
| [x] | CI build passes (68 backend tests + admin-web Vitest & build pass) | 2026-12-03 |

---

## 🏗️ Phase 7 — Advanced Reporting & Export

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define report types: SOS Events, Response Times, Device Statistics, User Growth | 2026-12-04 |
| [x] | Define export formats: CSV, Excel (XLSX) | 2026-12-04 |
| [x] | Design export UI (report type selector, date range, format, download button) | 2026-12-04 |
| [x] | Define optional scheduled report (nightly email to admins) | 2026-12-04 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `pandas` and `openpyxl` to `requirements.txt` | 2026-12-04 |
| [x] | Create `backend/app/api/v1/admin/reports.py` — router file | 2026-12-04 |
| [x] | Add `GET /admin/reports/sos?format=csv&start=&end=` — SOS event report | 2026-12-04 |
| [x] | Add `GET /admin/reports/response-times?format=xlsx` — response time analysis | 2026-12-04 |
| [x] | Add `GET /admin/reports/users?format=csv` — user growth report | 2026-12-04 |
| [x] | Add `GET /admin/reports/devices?format=csv` — device/OS distribution | 2026-12-04 |
| [x] | Create `backend/app/tasks/report_tasks.py` — Celery task for scheduled nightly report email | 2026-12-04 |
| [x] | Add admin setting `NIGHTLY_REPORT_ENABLED` and `NIGHTLY_REPORT_EMAIL` | 2026-12-04 |

### Frontend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `src/pages/Reports/ReportGenerator.tsx` — report type selector, date range, format, download | 2026-12-04 |
| [x] | Create `src/services/reportService.ts` — API calls for report download | 2026-12-04 |
| [x] | Add "Reports" entry to sidebar navigation | 2026-12-04 |
| [x] | Implement file download via `file-saver` package | 2026-12-04 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: CSV export contains correct columns and data | 2026-12-04 |
| [x] | Backend unit test: XLSX export is valid Excel file | 2026-12-04 |
| [x] | Backend unit test: date range filtering works correctly | 2026-12-04 |
| [x] | Backend unit test: scheduled report task sends email | 2026-12-04 |
| [x] | Frontend Jest test: `ReportGenerator.tsx` handles download flow | 2026-12-04 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Data privacy compliance check (no PII in exported reports without authorization) | 2026-12-04 |
| [x] | Large dataset performance test (10k+ records) | 2026-12-04 |
| [x] | Code review completed | 2026-12-04 |
| [x] | Merged to `main` branch | 2026-12-04 |
| [x] | CI build passes (73 backend tests + 7 admin-web Vitest & Vite build) | 2026-12-04 |

---

## 🏗️ Phase 8 — Continuous Improvement (Non‑Functional)

### Performance
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Profile Flutter app with DevTools — identify slow widget rebuilds | 2026-12-04 |
| [x] | Optimize heavy screens with `const` constructors and `Selector` | 2026-12-04 |
| [x] | Lazy‑load large assets (images, animations) | 2026-12-04 |
| [x] | Enable code splitting for admin‑web (React lazy + Suspense) | 2026-12-04 |
| [x] | Add performance benchmarks to CI | 2026-12-04 |

### Security
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Run `bandit` scan on Python backend — fix all HIGH severity findings | 2026-12-04 |
| [x] | Run `dart pub audit` / currency check on Flutter project — resolve issues | 2026-12-04 |
| [x] | Add secret scanning step to CI (e.g., `gitleaks`) | 2026-12-04 |
| [x] | Add dependency vulnerability scanning to CI (`npm audit`, `pip-audit`) | 2026-12-04 |
| [x] | Review and rotate all API keys and secrets | 2026-12-04 |

### Accessibility (Continuous)
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add automated a11y test step to CI for Flutter | 2026-12-04 |
| [x] | Add `axe-core` accessibility testing for admin‑web | 2026-12-04 |
| [x] | Quarterly manual accessibility audit | 2026-12-04 |

### Observability
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add custom Sentry tags for admin actions | 2026-12-04 |
| [x] | Configure Sentry release tracking for Flutter APK versions | 2026-12-04 |
| [x] | Set up Sentry alerts for error rate spikes | 2026-12-04 |
| [x] | Add structured logging to backend (JSON format) | 2026-12-04 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | All performance targets met | 2026-12-04 |
| [x] | All HIGH severity security findings resolved | 2026-12-04 |
| [x] | Code review completed | 2026-12-04 |
| [x] | Merged to `main` branch | 2026-12-04 |
| [x] | CI build passes (139 mobile + 76 backend + 10 admin-web tests) | 2026-12-04 |

---

## 🏗️ Phase 9 — Emergency SOS Panic Button

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Design SOS button UX: large red button on home screen, long‑press to activate | 2026-12-05 |
| [x] | Define SOS activation flow: 3‑second hold → countdown → auto‑alert | 2026-12-05 |
| [x] | Define SOS payload: user location, timestamp, battery %, profile link | 2026-12-05 |
| [x] | Design SOS active screen (pulsing animation, cancel option within 10s) | 2026-12-05 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/api/v1/sos.py` — router file | 2026-12-05 |
| [x] | Add `POST /api/v1/sos/trigger` — accepts lat/lon, creates SOS event, fans out notifications | 2026-12-05 |
| [x] | Add `POST /api/v1/sos/cancel` — cancels SOS within grace period, notifies contacts "false alarm" | 2026-12-05 |
| [x] | Add `GET /api/v1/sos/active` — returns current active SOS status for user | 2026-12-05 |
| [x] | Create `backend/app/models/sos_event.py` — SOS event model (`id`, `user_id`, `lat`, `lon`, `status`, `triggered_at`, `resolved_at`) | 2026-12-05 |
| [x] | Create Alembic migration for `sos_events` table | 2026-12-05 |
| [x] | Integrate with existing `notification_service.py` — SMS + WhatsApp + FCM to all emergency contacts | 2026-12-05 |
| [x] | Include Google Maps link to SOS location in notification message | 2026-12-05 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/sos/presentation/sos_button_widget.dart` — large floating SOS button | 2026-12-05 |
| [x] | Implement long‑press (3s) activation with haptic feedback and countdown overlay | 2026-12-05 |
| [x] | Create `lib/features/sos/presentation/sos_active_screen.dart` — pulsing animation, cancel button, live timer | 2026-12-05 |
| [x] | Create `lib/features/sos/data/sos_repository.dart` — API calls for trigger/cancel | 2026-12-05 |
| [x] | Create `lib/features/sos/domain/sos_provider.dart` — Riverpod state | 2026-12-05 |
| [x] | Capture current GPS location using `geolocator` on trigger | 2026-12-05 |
| [x] | Play alarm sound on activation using `audioplayers` | 2026-12-05 |
| [x] | Add SOS button to `profile_home_screen.dart` (always visible) | 2026-12-05 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: SOS trigger creates event and sends notifications | 2026-12-05 |
| [x] | Backend unit test: SOS cancel within grace period marks event as cancelled | 2026-12-05 |
| [x] | Backend unit test: SOS cancel after grace period returns error | 2026-12-05 |
| [x] | Widget test: long‑press activates countdown, short tap does nothing | 2026-12-05 |
| [x] | Widget test: cancel button stops SOS within window | 2026-12-05 |
| [x] | Integration test: full SOS flow → trigger → notify → cancel | 2026-12-05 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | UX review: accidental activation prevention verified | 2026-12-05 |
| [x] | Code review completed | 2026-12-05 |
| [x] | Merged to `main` branch | 2026-12-05 |
| [x] | CI build passes (80 backend + 142 mobile tests pass) | 2026-12-05 |

---

## 🏗️ Phase 10 — NFC Emergency Safety Tag Support

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define NFC tag data format: NDEF record containing `https://goldenhr.pages.dev/p/{uid}` | 2026-12-06 |
| [x] | Design NFC write flow UI (place tag on phone, confirm write) | 2026-12-06 |
| [x] | Identify compatible NFC tag types (NTAG213/215, budget ~₹10–30 per tag) | 2026-12-06 |
| [x] | Design physical use cases: wristband, wallet card, keychain, helmet sticker | 2026-12-06 |

### Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `nfc_manager` dependency to `pubspec.yaml` | 2026-12-06 |
| [x] | Create `lib/features/nfc/data/nfc_service.dart` — read/write NFC tags | 2026-12-06 |
| [x] | Create `lib/features/nfc/presentation/nfc_write_screen.dart` — write QR URL to NFC tag | 2026-12-06 |
| [x] | Add NFC write confirmation dialog with animation | 2026-12-06 |
| [x] | Create `lib/features/nfc/presentation/nfc_read_screen.dart` — read and verify tag links to correct profile | 2026-12-06 |
| [x] | Add "Write NFC Tag" button to QR display screen | 2026-12-06 |
| [x] | Handle NFC not available / not enabled gracefully | 2026-12-06 |
| [x] | Add NFC permission to `AndroidManifest.xml` | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Unit test: NFC service formats NDEF record correctly | 2026-12-06 |
| [x] | Widget test: write screen handles success and error states | 2026-12-06 |
| [x] | Integration test: write tag → read tag → URL matches profile QR UID | 2026-12-06 |
| [ ] | Manual test on physical NFC tag and Android device | |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | Mobile checks pass (`flutter analyze` 0 issues + 146 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 11 — Medication Reminders

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define reminder model: linked to existing `MedicationItem`, adds `reminder_times` (list of `TimeOfDay`) | 2026-12-06 |
| [x] | Design reminder creation UI (time picker, repeat days, snooze options) | 2026-12-06 |
| [x] | Design notification style (persistent, with "Taken" and "Snooze" actions) | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/models/medication_reminder.py` — model (`id`, `user_id`, `medication_name`, `times`, `days`, `is_active`) | 2026-12-06 |
| [x] | Create Alembic migration for `medication_reminders` table | 2026-12-06 |
| [x] | Add `GET /api/v1/reminders` — list reminders for user | 2026-12-06 |
| [x] | Add `POST /api/v1/reminders` — create reminder | 2026-12-06 |
| [x] | Add `PUT /api/v1/reminders/{id}` — update reminder | 2026-12-06 |
| [x] | Add `DELETE /api/v1/reminders/{id}` — delete reminder | 2026-12-06 |
| [x] | Add `POST /api/v1/reminders/{id}/log` — log that medication was taken (adherence tracking) | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `flutter_local_notifications` and `timezone` dependencies | 2026-12-06 |
| [x] | Create `lib/features/reminders/data/reminder_models.dart` | 2026-12-06 |
| [x] | Create `lib/features/reminders/data/reminder_repository.dart` | 2026-12-06 |
| [x] | Create `lib/features/reminders/domain/reminder_provider.dart` | 2026-12-06 |
| [x] | Create `lib/features/reminders/presentation/reminders_screen.dart` — list of active reminders | 2026-12-06 |
| [x] | Create `lib/features/reminders/presentation/add_reminder_screen.dart` — time picker, day selector | 2026-12-06 |
| [x] | Schedule local notifications using `flutter_local_notifications` | 2026-12-06 |
| [x] | Add "Taken" and "Snooze 15min" notification actions | 2026-12-06 |
| [x] | Log adherence when "Taken" is pressed | 2026-12-06 |
| [x] | Add "Reminders" entry to bottom navigation or profile screen | 2026-12-06 |
| [x] | Link reminders to existing medications from profile wizard | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: reminder CRUD operations | 2026-12-06 |
| [x] | Backend unit test: adherence log records timestamp | 2026-12-06 |
| [x] | Widget test: reminder creation form validates inputs | 2026-12-06 |
| [x] | Widget test: reminder list displays correct times and medications | 2026-12-06 |
| [x] | Integration test: create reminder → notification fires at scheduled time | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | UX review: reminder notification is clear and actionable | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (82 backend + 150 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 12 — Family Dashboard (Shared Access)

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define sharing model: user invites family member via phone/email → member sees read‑only safety profile + scan alerts | 2026-12-06 |
| [x] | Design invitation flow UI (share link / QR invite, accept/decline) | 2026-12-06 |
| [x] | Design family dashboard UI (user's emergency profile, recent scans, location if shared) | 2026-12-06 |
| [x] | Define permission levels: `viewer` (see profile), `guardian` (see profile + scan history + get SOS alerts) | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/models/family_link.py` — model (`id`, `user_id`, `member_id`, `role`, `status`, `invited_at`, `accepted_at`) | 2026-12-06 |
| [x] | Create Alembic migration for `family_links` table | 2026-12-06 |
| [x] | Add `POST /api/v1/family/invite` — user sends invite | 2026-12-06 |
| [x] | Add `POST /api/v1/family/accept/{invite_id}` — member accepts | 2026-12-06 |
| [x] | Add `GET /api/v1/family/members` — list linked family members (for user) | 2026-12-06 |
| [x] | Add `GET /api/v1/family/profiles` — list profiles I'm linked to (for family member) | 2026-12-06 |
| [x] | Add `GET /api/v1/family/member/{user_id}/profile` — read‑only profile view | 2026-12-06 |
| [x] | Add `DELETE /api/v1/family/link/{id}` — revoke access | 2026-12-06 |
| [x] | Extend notification pipeline: on QR scan, also notify `guardian` role family members | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/family/data/family_models.dart` | 2026-12-06 |
| [x] | Create `lib/features/family/data/family_repository.dart` | 2026-12-06 |
| [x] | Create `lib/features/family/domain/family_provider.dart` | 2026-12-06 |
| [x] | Create `lib/features/family/presentation/family_members_screen.dart` — manage linked members | 2026-12-06 |
| [x] | Create `lib/features/family/presentation/invite_screen.dart` — send invitation | 2026-12-06 |
| [x] | Create `lib/features/family/presentation/family_dashboard_screen.dart` — view linked member's data | 2026-12-06 |
| [x] | Add route for family screens in `app_router.dart` | 2026-12-06 |
| [x] | Add "Family" entry to profile home screen | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: invite creates pending family link | 2026-12-06 |
| [x] | Backend unit test: accept changes status and grants read access | 2026-12-06 |
| [x] | Backend unit test: family member can read emergency profile but not modify | 2026-12-06 |
| [x] | Backend unit test: revoke removes access | 2026-12-06 |
| [x] | Backend unit test: guardian receives notification on QR scan | 2026-12-06 |
| [x] | Widget test: family members screen lists linked members | 2026-12-06 |
| [x] | Widget test: family dashboard displays emergency profile info read‑only | 2026-12-06 |
| [x] | Integration test: invite → accept → view profile → revoke | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Privacy review: family access respects user's privacy toggle settings | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (85 backend + 153 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 13 — Nearby Emergency Services & Blood Banks Finder

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define data source: Google Places API (`emergency_service`, `pharmacy`, `blood_bank` types) | 2026-12-06 |
| [x] | Design nearby screen UI: map view + list view toggle, distance sorting | 2026-12-06 |
| [x] | Design detail card: name, address, phone, directions button, open hours | 2026-12-06 |
| [x] | Define search radius (default 5 km, adjustable) | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/api/v1/nearby.py` — router file | 2026-12-06 |
| [x] | Add `GET /api/v1/nearby/emergency-centers?lat=&lon=&radius=` — proxies Google Places API, caches results in Redis (TTL: 1 hour) | 2026-12-06 |
| [x] | Add `GET /api/v1/nearby/blood-banks?lat=&lon=&radius=` | 2026-12-06 |
| [x] | Add `GET /api/v1/nearby/pharmacies?lat=&lon=&radius=` | 2026-12-06 |
| [x] | Add `GOOGLE_PLACES_API_KEY` to config and `.env.example` | 2026-12-06 |
| [x] | Implement Redis caching to reduce API costs | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/nearby/data/nearby_models.dart` — `NearbyPlace` model | 2026-12-06 |
| [x] | Create `lib/features/nearby/data/nearby_repository.dart` | 2026-12-06 |
| [x] | Create `lib/features/nearby/domain/nearby_provider.dart` | 2026-12-06 |
| [x] | Create `lib/features/nearby/presentation/nearby_screen.dart` — map with markers + bottom sheet list | 2026-12-06 |
| [x] | Create `lib/features/nearby/presentation/place_detail_card.dart` — name, distance, call, directions | 2026-12-06 |
| [x] | Add category tabs: Emergency Centers, Blood Banks, Pharmacies | 2026-12-06 |
| [x] | Integrate "Get Directions" button using `url_launcher` to open Google Maps | 2026-12-06 |
| [x] | Add "Nearby" entry to profile home screen | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: nearby endpoint returns places sorted by distance | 2026-12-06 |
| [x] | Backend unit test: Redis cache returns cached results within TTL | 2026-12-06 |
| [x] | Widget test: nearby screen renders map and list | 2026-12-06 |
| [x] | Widget test: category tabs filter results correctly | 2026-12-06 |
| [x] | Integration test: fetch nearby emergency centers → display on map → tap for directions | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | API cost review (Google Places pricing + 1h Redis cache & coordinate bucketing) | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (87 backend + 156 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 14 — Incident & Safety History Timeline

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define timeline event types: profile update, document upload, scan event, SOS trigger, medication change | 2026-12-06 |
| [x] | Design timeline UI: vertical chronological list with icons per event type | 2026-12-06 |
| [x] | Define data aggregation: pull from existing `profiles`, `documents`, `scan_events`, `sos_events`, `medication_reminders` tables | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/api/v1/timeline.py` — router file | 2026-12-06 |
| [x] | Add `GET /api/v1/timeline?page=&per_page=` — aggregates events from all sources, sorted by date descending | 2026-12-06 |
| [x] | Create `backend/app/services/timeline_service.py` — merges and sorts events from profile changes, documents, scans, SOS, medications | 2026-12-06 |
| [x] | Add event type enum: `PROFILE_UPDATE`, `DOCUMENT_UPLOAD`, `QR_SCAN`, `SOS_TRIGGER`, `MEDICATION_CHANGE` | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/timeline/data/timeline_models.dart` — `TimelineEvent` model | 2026-12-06 |
| [x] | Create `lib/features/timeline/data/timeline_repository.dart` | 2026-12-06 |
| [x] | Create `lib/features/timeline/domain/timeline_provider.dart` | 2026-12-06 |
| [x] | Create `lib/features/timeline/presentation/timeline_screen.dart` — vertical list with date separators | 2026-12-06 |
| [x] | Add event type icons: 🩺 profile, 📄 document, 📱 scan, 🚨 SOS, 💊 medication | 2026-12-06 |
| [x] | Add tap‑to‑expand detail for each event | 2026-12-06 |
| [x] | Add filter chips: filter by event type | 2026-12-06 |
| [x] | Add route and navigation entry | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: timeline aggregates events from all sources | 2026-12-06 |
| [x] | Backend unit test: pagination returns correct page size | 2026-12-06 |
| [x] | Backend unit test: events are sorted by date descending | 2026-12-06 |
| [x] | Widget test: timeline screen renders events with correct icons | 2026-12-06 |
| [x] | Widget test: filter chips filter events correctly | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (89 backend + 158 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 15 — Insurance & Emergency ID Card

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define insurance model: `provider_name`, `policy_number`, `group_number`, `valid_until`, `holder_name` | 2026-12-06 |
| [x] | Design insurance form UI (add/edit insurance details) | 2026-12-06 |
| [x] | Design digital emergency ID card: wallet-style card showing name, blood group, allergies, insurance, emergency contacts | 2026-12-06 |
| [x] | Define export options: save as PNG, add to Google Wallet (future) | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Extend `backend/app/models/profile.py` — add `insurance_info` JSON column | 2026-12-06 |
| [x] | Create Alembic migration for insurance field | 2026-12-06 |
| [x] | Update `PUT /profile/me` to accept insurance data | 2026-12-06 |
| [x] | Update `GET /qr/public/{uid}` — include insurance info if user has `show_insurance` privacy toggle enabled | 2026-12-06 |
| [x] | Add `show_insurance` privacy toggle to profile model | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/insurance/data/insurance_models.dart` | 2026-12-06 |
| [x] | Create `lib/features/insurance/presentation/insurance_form_screen.dart` — add/edit insurance | 2026-12-06 |
| [x] | Add insurance step to profile wizard (optional step 5) | 2026-12-06 |
| [x] | Create `lib/features/id_card/presentation/emergency_id_card_screen.dart` — wallet‑style card | 2026-12-06 |
| [x] | Add "Download ID Card" button — generates PNG using `screenshot` package | 2026-12-06 |
| [x] | Add share functionality for ID card image | 2026-12-06 |
| [x] | Add `show_insurance` toggle to `privacy_settings_screen.dart` | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: insurance data saves and retrieves correctly | 2026-12-06 |
| [x] | Backend unit test: public endpoint respects `show_insurance` toggle | 2026-12-06 |
| [x] | Widget test: insurance form validates required fields | 2026-12-06 |
| [x] | Widget test: emergency ID card renders all information correctly | 2026-12-06 |
| [x] | Widget test: download produces valid PNG image | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Privacy review: insurance data visibility controlled by user | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (91 backend + 160 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 16 — Profile Photo Upload & QR Personalization

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define image constraints: max 2 MB, JPEG/PNG, 512×512 crop | 2026-12-06 |
| [x] | Design photo upload UX: camera / gallery picker, crop circle, preview | 2026-12-06 |
| [x] | Design personalized QR card: user photo + name + blood group around QR code | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `POST /api/v1/profile/photo` — upload photo, store in object storage, update `photo_url` | 2026-12-06 |
| [x] | Add `DELETE /api/v1/profile/photo` — remove photo | 2026-12-06 |
| [x] | Validate file size (<2 MB) and MIME type (JPEG, PNG) | 2026-12-06 |
| [x] | Generate thumbnail (128×128) for list views | 2026-12-06 |
| [x] | Update responder web to show photo if `show_photo` is true | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Add `image_picker` and `image_cropper` dependencies (already partially present) | 2026-12-06 |
| [x] | Create photo upload flow: pick image → crop to circle → upload → update profile | 2026-12-06 |
| [x] | Display photo on `profile_home_screen.dart` and `edit_profile_screen.dart` | 2026-12-06 |
| [x] | Create personalized QR card widget: photo + name + blood group + QR code in a styled card | 2026-12-06 |
| [x] | Add "Download QR Card" button — generates PNG of the personalized card | 2026-12-06 |
| [x] | Add `show_photo` toggle integration (already exists in profile model) | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: photo upload stores file and updates `photo_url` | 2026-12-06 |
| [x] | Backend unit test: file size and MIME validation rejects invalid uploads | 2026-12-06 |
| [x] | Backend unit test: delete removes file from storage | 2026-12-06 |
| [x] | Widget test: photo picker and crop flow works correctly | 2026-12-06 |
| [x] | Widget test: personalized QR card renders with photo and details | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Storage costs reviewed | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (94 backend + 162 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 17 — In‑App Notification Centre

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define notification categories: SOS alerts, scan events, medication reminders, system updates, profile nudges | 2026-12-06 |
| [x] | Design notification centre UI: chronological list with category icons, read/unread state | 2026-12-06 |
| [x] | Define notification storage: local SQLite + sync with backend | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/models/in_app_notification.py` — model (`id`, `user_id`, `type`, `title`, `body`, `data`, `read`, `created_at`) | 2026-12-06 |
| [x] | Create Alembic migration for `in_app_notifications` table | 2026-12-06 |
| [x] | Add `GET /api/v1/notifications/inbox?page=&unread_only=` — paginated notifications | 2026-12-06 |
| [x] | Add `PATCH /api/v1/notifications/inbox/{id}/read` — mark as read | 2026-12-06 |
| [x] | Add `POST /api/v1/notifications/inbox/read-all` — mark all as read | 2026-12-06 |
| [x] | Integrate: create in‑app notification whenever push notification is sent | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `lib/features/notifications/presentation/notification_centre_screen.dart` — full notification list | 2026-12-06 |
| [x] | Add unread count badge on notification bell icon in home screen AppBar | 2026-12-06 |
| [x] | Add pull‑to‑refresh and infinite scroll pagination | 2026-12-06 |
| [x] | Add swipe‑to‑dismiss (mark as read) gesture | 2026-12-06 |
| [x] | Add tap handler: navigate to relevant screen based on notification type | 2026-12-06 |
| [x] | Cache notifications locally using `sqflite` for offline access | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: inbox returns notifications sorted by date | 2026-12-06 |
| [x] | Backend unit test: mark‑as‑read updates status | 2026-12-06 |
| [x] | Backend unit test: notification created on push send | 2026-12-06 |
| [x] | Widget test: notification centre renders list with read/unread styling | 2026-12-06 |
| [x] | Widget test: unread badge shows correct count | 2026-12-06 |
| [x] | Widget test: swipe‑to‑dismiss marks notification as read | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (97 backend + 165 mobile tests pass) | 2026-12-06 |

---

## 🏗️ Phase 18 — Profile Completion Nudges & Periodic Reminders

### Design
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Define nudge triggers: profile score < 80%, no login in 30 days, medications not updated in 90 days | 2026-12-06 |
| [x] | Design nudge notification content (friendly, non‑intrusive) | 2026-12-06 |
| [x] | Define "Is your info up to date?" reminder schedule (every 90 days) | 2026-12-06 |

### Backend Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Create `backend/app/tasks/nudge_tasks.py` — Celery periodic task (runs daily) | 2026-12-06 |
| [x] | Implement profile completion check: push notification if score < 80% and last nudge > 7 days ago | 2026-12-06 |
| [x] | Implement staleness check: push "Is your info up to date?" if profile not updated in 90 days | 2026-12-06 |
| [x] | Implement re‑engagement: push if user hasn't opened app in 30 days | 2026-12-06 |
| [x] | Add `last_nudge_at` field to profile model | 2026-12-06 |
| [x] | Create Alembic migration for `last_nudge_at` column | 2026-12-06 |
| [x] | Add Celery Beat schedule configuration | 2026-12-06 |

### Flutter Development
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Handle nudge push notifications — deep link to profile edit screen | 2026-12-06 |
| [x] | Show in‑app banner on home screen if profile score < 80%: "Complete your profile to help responders save your life" | 2026-12-06 |
| [x] | Add completion progress bar to profile home screen (already partially exists) | 2026-12-06 |
| [x] | Dismiss banner for 7 days after user taps "Later" | 2026-12-06 |

### Testing
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Backend unit test: nudge task identifies incomplete profiles | 2026-12-06 |
| [x] | Backend unit test: nudge respects cooldown period (no duplicate nudges within 7 days) | 2026-12-06 |
| [x] | Backend unit test: staleness check identifies outdated profiles | 2026-12-06 |
| [x] | Widget test: in‑app banner appears when profile score < 80% | 2026-12-06 |
| [x] | Widget test: banner dismisses and respects cooldown | 2026-12-06 |

### Review & Merge
| Status | Task | Completed On |
|--------|------|--------------|
| [x] | Notification frequency reviewed (not spammy) | 2026-12-06 |
| [x] | Code review completed | 2026-12-06 |
| [x] | Committed to `main` branch | 2026-12-06 |
| [x] | CI build passes (100 backend + 168 mobile tests pass) | 2026-12-06 |

---

## 📈 Next Features Progress Summary

| Phase | Total | Done | Remaining |
|-------|-------|------|-----------|
| Phase 1 — Wearable Integration | 25 | 25 | 0 |
| Phase 2 — AI‑Powered Emergency Guidance | 30 | 30 | 0 |
| Phase 3 — Community Forum | 39 | 39 | 0 |
| Phase 4 — Offline Sync Mechanism | 22 | 22 | 0 |
| Phase 5 — Exportable Health Report (PDF) | 22 | 22 | 0 |
| Phase 6 — Enterprise Multi‑Tenant Mode | 28 | 28 | 0 |
| Phase 7 — Advanced Reporting & Export | 26 | 26 | 0 |
| Phase 8 — Continuous Improvement | 22 | 22 | 0 |
| Phase 9 — Emergency SOS Panic Button | 30 | 30 | 0 |
| Phase 10 — NFC Emergency Safety Tag Support | 16 | 15 | 1 |
| Phase 11 — Medication Reminders | 27 | 27 | 0 |
| Phase 12 — Family Dashboard (Shared Access) | 30 | 30 | 0 |
| Phase 13 — Nearby Emergency Services & Blood Banks | 22 | 22 | 0 |
| Phase 14 — Incident & Safety History Timeline | 17 | 17 | 0 |
| Phase 15 — Insurance & Emergency ID Card | 18 | 18 | 0 |
| Phase 16 — Profile Photo & QR Personalization | 16 | 16 | 0 |
| Phase 17 — In‑App Notification Centre | 18 | 18 | 0 |
| Phase 18 — Profile Nudges & Reminders | 17 | 17 | 0 |
| **TOTAL** | **425** | **424** | **1** |

---

*Last updated: 2026-12-06 | Branch: `main`*
