# Phase 14 — Incident & Safety History Timeline Design Specification

## 1. Event Types & Sources
Events are aggregated across existing domain tables into a unified chronological feed sorted descending by UTC timestamp:

| Enum (`TimelineEventType`) | Icon | Backend Source Table | Summary & Metadata |
|---|---|---|---|
| `PROFILE_UPDATE` | 🩺 | `profiles` | Blood group, profile completion status, allergies count |
| `DOCUMENT_UPLOAD` | 📄 | `documents` | File name, document category (`prescription`, `lab_report`, etc.), MIME & size |
| `QR_SCAN` | 📱 | `scan_events` | Responder name/hospital, approximate area, Maps URL, false alarm status |
| `SOS_TRIGGER` | 🚨 | `sos_events` | SOS status (`active`/`cancelled`/`resolved`), battery %, Maps link |
| `MEDICATION_CHANGE` | 💊 | `medication_reminders` / `profiles.medications` | Medication name, dosage, scheduled times, active status |

## 2. API & Pagination
- `GET /api/v1/timeline?page=1&per_page=20&event_type=`
- Aggregates user-scoped records across all sources, filters optionally by `event_type`, sorts descending by `timestamp`, and returns `{items, total, page, per_page, has_more}`.

## 3. Flutter Timeline UI (`TimelineScreen` — `/timeline`)
- Filter chips across all 5 event types + `All`.
- Chronological vertical timeline grouped by date headers (`Today`, `Yesterday`, `dd MMM yyyy`) with colored connector line and event-type icon badges.
- Tap-to-expand event cards revealing full metadata details.
