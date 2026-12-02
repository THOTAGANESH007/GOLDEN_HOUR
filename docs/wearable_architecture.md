# Phase 1 — Wearable Integration Architecture & Design

## 1. Target Platforms
- **Initial (v1.1):** **Wear OS (Android)** via Flutter `wear` companion support (`AmbientMode` / round & square watch face layouts, hardware button listener, data-only FCM sync).
- **Future:** **Apple Watch (watchOS)** via `WatchConnectivity` and APNs silent background push (`content-available: 1`).

---

## 2. API Contract (`POST /api/v1/wearable/*`)

| Endpoint | Method | Auth | Purpose |
| :--- | :--- | :--- | :--- |
| `/api/v1/wearable/register` | `POST` | Bearer JWT | Registers or updates a wearable device token (`wear_os` / `watch_os`) for the authenticated user. |
| `/api/v1/wearable/devices` | `GET` | Bearer JWT | Lists all registered wearable devices and their active status. |
| `/api/v1/wearable/{device_id}` | `DELETE` | Bearer JWT | Unregisters/revokes a paired wearable device. |
| `/api/v1/wearable/sos` | `POST` | Bearer JWT | Triggers an emergency SOS from the watch, reusing the `ScanEvent` + multi-channel notification pipeline (WhatsApp + FCM). |
| `/api/v1/wearable/profile-summary` | `GET` | Bearer JWT | Returns minimal emergency medical fields (`qr_uid`, `qr_url`, `blood_group`, `allergies`, `primary_contact_*`) optimized for small watch screens. |

### `POST /api/v1/wearable/register` Contract
```json
// Request
{
  "token": "fcm-or-apns-wearable-token",
  "platform": "wear_os",
  "device_name": "Galaxy Watch 6"
}

// Response (201 Created / 200 OK)
{
  "id": "uuid",
  "user_id": "uuid",
  "token": "fcm-or-apns-wearable-token",
  "platform": "wear_os",
  "device_name": "Galaxy Watch 6",
  "is_active": true,
  "registered_at": "2026-12-02T17:10:00Z",
  "last_seen_at": "2026-12-02T17:10:00Z"
}
```

---

## 3. Minimal Watch App UI Layout

Designed for circular (`384×384`–`454×454`) and rectangular Wear OS viewports with high contrast and Ambient Mode support:

```text
+-----------------------------------+
|  ● Connected   [Wear OS]    O+    |  <-- Status dot + Blood Group badge
|                                   |
|          +-------------+          |
|          |  [ QR IMG ] |          |  <-- Compact QR Code (tap to enlarge)
|          +-------------+          |
|       UID: X7K2M9QP • Tap         |
|                                   |
|     [ 🚨 HOLD 2s FOR SOS ]        |  <-- Red SOS button or Hardware button
+-----------------------------------+
```

- **Mode 1 (QR Watch Face):** Shows blood group pill, scannable QR code (`qr_url`), and connection badge.
- **Mode 2 (SOS Trigger):** Pressing/holding the SOS button or hardware side button (`LogicalKeyboardKey.gameButtonA` / `camera` / `power` event hook) triggers `POST /api/v1/wearable/sos` with GPS coordinates if available.

---

## 4. Security Model
- **Transport Security:** TLS 1.3 enforced via Caddy reverse proxy; **mutual TLS (mTLS)** supported at the reverse-proxy / ingress layer for dedicated standalone watch-to-API clients using per-device client certificates.
- **Identity & Scoped Auth:** Bearer JWT tokens paired with explicit user consent and device-token ownership checks (`user_id == current_user.id`) so a wearable device can never access or revoke another user's records.
- **Minimal Exposure (`GET /profile-summary`):** Only returns emergency-critical fields (`qr_uid`, `blood_group`, top `allergies`, `primary_contact_phone`), respecting `show_name` privacy toggles and omitting sensitive vaults/files.

