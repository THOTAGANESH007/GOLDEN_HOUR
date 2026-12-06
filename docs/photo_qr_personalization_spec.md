# Phase 16 — Profile Photo Upload & QR Personalization Design Specification

## 1. Image Constraints & Storage
- **Accepted formats**: JPEG (`.jpg`, `.jpeg`, `image/jpeg`), PNG (`.png`, `image/png`)
- **Max size**: **2 MB** (`2 * 1024 * 1024` bytes)
- **Crop & Dimensions**: Client crops to circular 512×512 (`CropStyle.circle`, `maxWidth: 512, maxHeight: 512`), backend additionally generates a **128×128 thumbnail** via Pillow (`Image.thumbnail((128, 128))`) saved alongside the full avatar in object storage.
- **Privacy (`show_photo`)**: `GET /api/v1/qr/public/{uid}` and responder web (`CriticalInfoCard.jsx`) display `photo_url` strictly when `profile.show_photo == True`.

## 2. Backend Endpoints
- `POST /api/v1/profile/photo` (and `/api/v1/profile/me/photo` alias): validates <2 MB + JPEG/PNG MIME, saves original + 128×128 thumbnail, updates `profile.photo_url`, returns `ProfileResponse` (with `thumbnail_url`).
- `DELETE /api/v1/profile/photo` (and `/api/v1/profile/me/photo` alias): deletes stored image & thumbnail from storage and clears `profile.photo_url`.

## 3. Flutter UI
- **Photo Picker & Circular Crop (`EditProfileScreen`)**: Camera/Gallery picker → circular cropper → upload progress → remove option.
- **Personalized QR Card (`PersonalizedQrCard` + `QRDisplayScreen`)**: Displays avatar (when `showPhoto`), patient name, blood group badge, QR UID, scannable QR code, and **"Download QR Card"** button producing a PNG image via `screenshot`.
