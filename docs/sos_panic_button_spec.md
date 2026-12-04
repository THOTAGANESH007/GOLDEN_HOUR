# Emergency SOS Panic Button Specification (Phase 9)

## 1. UX & Accidental Activation Prevention
- **Home Screen Floating Button (`SosButtonWidget`):**
  - Always visible red emergency pill/FAB anchored at the bottom-right of `ProfileHomeScreen`.
  - **Short Tap Guard:** Single tap displays a non-destructive prompt (`Hold SOS for 3 seconds to activate`) and never triggers an alert.
  - **3-Second Hold Activation:** Continuous press triggers haptic pulses (`HapticFeedback.heavyImpact`), animates a circular progress ring & 3 → 2 → 1 countdown overlay, and fires `SosNotifier.triggerSos()` once the hold completes.

## 2. SOS Payload & Backend API
- **Trigger Payload:** `lat`, `lon` (via `geolocator`), `battery_percent`, `profile_link` (`https://goldenhr.pages.dev/p/{qr_uid}`), `triggered_at`.
- **Endpoints (`backend/app/api/v1/sos.py`):**
  - `POST /api/v1/sos/trigger`: Creates `sos_events` row (`status = "active"`), constructs Google Maps link (`https://maps.google.com/?q={lat},{lon}`), and dispatches WhatsApp + FCM alerts to all emergency contacts.
  - `POST /api/v1/sos/cancel`: Allowed strictly within the **10-second grace period** (`SOS_CANCEL_GRACE_SECONDS = 10`); marks event `status = "cancelled"`, sets `resolved_at`, and dispatches `"FALSE ALARM"` follow-up notifications. Requests after 10 seconds return HTTP `400`.
  - `GET /api/v1/sos/active`: Returns the active `SosEvent` (with remaining grace seconds) or `null`.

## 3. SOS Active Screen & Alarm Audio
- **`SosActiveScreen`:** High-contrast red emergency overlay with pulsing halo animation, live elapsed timer, GPS / Google Maps status, alarm tone playback via `audioplayers` (`AudioPlayer`), and a prominent **Cancel SOS** button active during the 10-second grace window.

