# NFC Emergency Safety Tag Specification (Phase 10)

## 1. NDEF Data Format
- **Record Standard:** NFC Forum Well-Known URI Record (`TypeNameFormat.wellKnown`, Type `0x55` / `'U'`).
- **Payload Layout:** URI Identifier Code (`0x04` for `https://`) followed by UTF-8 path bytes (`goldenhr.pages.dev/p/{uid}` or configured responder URL).
- **Canonical Emergency URL:** `https://goldenhr.pages.dev/p/{uid}` (~33 bytes total NDEF payload, easily fitting inside 144-byte NTAG213 tags).

## 2. Compatible Hardware & Physical Use Cases
- **Supported Chips:** ISO 14443-A **NTAG213** (144 bytes usable), **NTAG215** (504 bytes usable), **NTAG216** (~₹10–₹30 per tag).
- **Physical Form Factors:**
  - **Wristband** — Waterproof silicone band for runners, cyclists, and seniors.
  - **Wallet Card** — PVC card carried alongside government ID.
  - **Keychain Fob** — Attached to house or vehicle keys.
  - **Helmet Sticker** — Weatherproof 25mm circular tag mounted on motorcycle/cycling helmets.

## 3. NFC Read/Write Flow UI
- **Pre-flight Check:** Uses `NfcManager.instance.checkAvailability()` to detect `enabled`, `disabled`, or `unsupported` states and show actionable guidance without crashing on non-NFC phones.
- **Write Screen (`NfcWriteScreen`):** Prompts user to hold tag near phone NFC antenna, writes NDEF URI record, and presents animated write confirmation dialog with direct jump to **Verify Tag**.
- **Read/Verify Screen (`NfcReadScreen`):** Reads NDEF message back from the tag, extracts `{uid}`, and confirms exact match against the active Golden Hour profile QR UID.
