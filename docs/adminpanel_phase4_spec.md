# Admin Panel Phase 4 — Document & QR Management Spec

## 1. Document Management Page
- Filters: search query (filename / owner email / owner name), document type (`prescription`, `lab_report`, `discharge_summary`, `insurance_card`, `other`), start/end upload date.
- Table columns: File Name, Type badge, Owner, Uploaded Date, Size, Actions (`View`, `Delete`).
- Detail view: file metadata, visual preview for images / download button via `download_url`, and storage+DB delete.

## 2. QR Management Page
- Summary list of issued QR UIDs with owner identity, `Active` / `Revoked` status chip, total scan count, and last scanned timestamp.
- Detail view: rendered QR code SVG (`qrcode.react`), public responder link, scan location history table (area, coordinates, responder, timestamp), and `Revoke` / `Regenerate UID` actions.

## 3. Document Upload Policy (Platform Reference)
- Supported UX: drag-and-drop dropzone or file picker.
- Allowed types: PDF, PNG, JPEG, WEBP (`application/pdf`, `image/png`, `image/jpeg`, `image/webp`).
- Max file size: 10 MB (`10 * 1024 * 1024` bytes).
