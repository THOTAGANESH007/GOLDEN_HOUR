# Phase 15 — Insurance & Emergency ID Card Design Specification

## 1. Insurance Data Model (`InsuranceInfo`)
- `provider_name` (`String`, required) — e.g., `"Star Health Insurance"`
- `policy_number` (`String`, required) — e.g., `"SH-8842-9910"`
- `group_number` (`String?`, optional) — corporate / family floater group code
- `valid_until` (`String?`, optional) — ISO date or `MM/YYYY` expiry
- `holder_name` (`String?`, optional) — primary policyholder name

## 2. Privacy Controls (`show_insurance`)
- `profiles.insurance_info` (`JSON`) + `profiles.show_insurance` (`Boolean`, default `True`)
- Exposed in `GET /api/v1/qr/public/{uid}` **only** when `profile.show_insurance == True`.
- Editable via `PrivacySettingsScreen` (`PATCH /api/v1/profile/me/privacy`).

## 3. UI & Export
- **`InsuranceFormScreen` (`/profile/insurance`)** + **Wizard Step 5 (optional Insurance step)** for managing policy fields with input validation.
- **`EmergencyIdCardScreen` (`/id-card`)**:
  - Wallet-style front/back medical ID card displaying holder name, emergency QR UID/badge, blood group, allergies, medications, insurance summary, and primary emergency contacts.
  - **"Download ID Card"**: Captures the card widget cleanly as PNG bytes via `screenshot` (`ScreenshotController`) and saves to temporary/cache storage.
  - **"Share ID Card"**: Exports the captured PNG via `share_plus`.
  - Future hook placeholder note for **Add to Google Wallet** pass integration.
