# Exportable Health Report (PDF) Specification — Phase 5

## 1. Report Layout Architecture
Generated locally using `pdf` (`pw.Document` / `pw.MultiPage` on A4 format, margins `32pt`):
1. **Branded Header:**
   - Golden Hour logo (`assets/images/app_icon.png`, rendered top-left when asset bundle is available).
   - Title: `GOLDEN HOUR - EMERGENCY HEALTH REPORT`
   - Patient summary row: Name (or Redacted per privacy consent), Date of Birth / Age, Gender, Emergency QR UID, and report generation UTC timestamp.
2. **Critical Alert / Blood Group Card:**
   - High-contrast blood group badge (`blood_group` or `Not Specified`), Organ Donor indicator (`is_organ_donor`), and emergency treating physician details (`doctor_name`, `doctor_phone`).
3. **Allergies & Chronic Conditions:**
   - Bulleted/chip section for **Critical Allergies** (`allergies`) with "None declared" fallback.
   - Section for **Chronic Medical Conditions**, **Past Surgeries**, and **Medical Implants**.
4. **Current Medications Table:**
   - Structured 3-column table (`Medication Name`, `Dosage`, `Frequency`).
5. **Emergency Contacts Directory:**
   - Table listing `Name`, `Relationship`, `Phone`, and `Alert Channels` (WhatsApp / QR Scan notifications).
6. **Footer & Disclaimer:**
   - Generation timestamp, page indicator (`Page X of Y`), and statutory/clinical disclaimer.

## 2. Sharing & Storage Options
- **App Cache Storage:** Persists generated PDFs to the application temporary cache directory via `path_provider.getTemporaryDirectory()` (`golden_hour_health_report_<timestamp>.pdf`) so temporary exports do not bloat permanent app storage.
- **In-App Preview:** Embedded `PdfPreview` (`printing`) lets the user inspect layout, print directly, or share prior to saving.
- **OS Share Intent & Email:** Integrated via `share_plus` (`Share.shareXFiles` with MIME type `application/pdf` and email-friendly subject/body).

## 3. Legal & Privacy Compliance Review
- **User-Initiated Export Only:** Exported PDFs contain Sensitive Personal Data / Medical Information (SPDMI) under India's DPDPA 2023. Generation runs entirely on-device from the authenticated user's profile and is shared only via explicit user tap/OS share intent.
- **Clinical Disclaimer:** Every page footer clearly states that the document is a user-supplied emergency summary intended to assist first responders during the golden hour, does not constitute clinical diagnosis or a certified hospital EHR, and should be verified clinically where possible.
- **File Footprint Guard:** Text-first vector layout + compressed 40x40pt header emblem keeps output well under the 5 MB limit (typically < 100 KB).

