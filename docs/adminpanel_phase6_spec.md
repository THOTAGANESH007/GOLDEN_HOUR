# Admin Panel Phase 6 — Analytics Dashboard Specification

## 1. Key Metrics (Zero-PII Aggregates)
- **Overview Cards:** Total Users, Active Users, SOS Alerts Today, Active QRs, 30-Day Scan Count, New Registrations (7d).
- **Top Scanned QRs:** Anonymized `qr_uid` and scan count (no patient names, emails, or medical PII).

## 2. Chart Types & Layout
- **SOS Trend Line Chart (`recharts` `LineChart`):** Daily SOS alert counts over the trailing 30 days.
- **User Registrations Bar Chart (`recharts` `BarChart`):** Daily new user registrations over the trailing 30 days.
- **Scan Location Heat Map (`react-leaflet` `MapContainer` + weighted `CircleMarker`):** Geographic density buckets aggregated to 3 decimal degrees (~110m privacy rounding).

## 3. Caching & Security
- All `/api/v1/admin/analytics/*` endpoints require `SUPER_ADMIN`, `MANAGER`, or `VIEWER`.
- Aggregated responses are cached in Redis for **300 seconds (5 minutes)** keyed by endpoint + tenant scope + window days.
