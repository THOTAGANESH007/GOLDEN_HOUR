# Advanced Reporting & Export Specification (Phase 7)

## 1. Report Types
1. **SOS / Emergency Scan Events (`sos`):**
   - Route: `GET /api/v1/admin/reports/sos?format=csv|xlsx&start=<ISO>&end=<ISO>`
   - Columns: `event_id`, `qr_uid`, `scanned_at`, `device_type`, `location_area`, `sms_sent`, `whatsapp_sent`, `fcm_sent`, `email_sent`, `notification_suppressed`, `is_false_alarm`.
   - Privacy Guard: Excludes direct patient names/phones/email/exact GPS coordinates unless authorized/aggregated, preventing accidental PII leakage in spreadsheet exports.
2. **Response Times Analysis (`response-times`):**
   - Route: `GET /api/v1/admin/reports/response-times?format=csv|xlsx&start=<ISO>&end=<ISO>`
   - Columns: `event_id`, `qr_uid`, `scanned_at`, `device_type`, `channels_dispatched_count`, `notification_suppressed`, `is_false_alarm`, `response_tier` (`immediate` | `fallback` | `suppressed`).
3. **User Growth (`users`):**
   - Route: `GET /api/v1/admin/reports/users?format=csv|xlsx&start=<ISO>&end=<ISO>`
   - Daily aggregated signup cohort metrics: `date`, `new_users`, `consented_users`, `active_tenants_count`, `cumulative_users` (no raw user phone/email PII exported).
4. **Device & OS Distribution (`devices`):**
   - Route: `GET /api/v1/admin/reports/devices?format=csv|xlsx&start=<ISO>&end=<ISO>`
   - Breakdown across `WearableDevice` + `ScanEvent.device_type`: `category` (`wearable` | `scanner`), `platform`, `active_count`, `total_count`.

## 2. Export Formats & Performance
- Supported via `format=csv` (`text/csv`, UTF-8 CSV attachment) and `format=xlsx` (`application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` built using `pandas` + `openpyxl`).
- Vectorized `pandas.DataFrame` formatting handles 10,000+ rows in memory under ~0.5s cleanly with `BytesIO` streaming.

## 3. Admin UI (`ReportGenerator.tsx`)
- Located under **Reports** in the Admin Portal sidebar (`reportService.ts` + `file-saver` `saveAs`).
- Controls: Report Type selector (`SOS Events`, `Response Times`, `User Growth`, `Device Statistics`), Start Date & End Date pickers, Export Format toggle (`CSV` / `Excel (XLSX)`), and **Download Report** button.

## 4. Scheduled Nightly Report
- Admin configuration in `Settings`: `nightly_report_enabled: bool = False`, `nightly_report_email: str = ""`.
- Celery Beat / Worker task `app.tasks.report_tasks.send_nightly_admin_report` runs daily at 10:00 PM IST when `NIGHTLY_REPORT_ENABLED=true`, summarizes previous 24h SOS & growth metrics as CSV attachment/summary, and delivers via Resend email API to `NIGHTLY_REPORT_EMAIL`.

