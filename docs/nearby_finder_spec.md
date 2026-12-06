# Phase 13 — Nearby Emergency Services & Blood Banks Finder Design Specification

## 1. Data Source & Cost Control
- **Google Places API** (proxied exclusively through the FastAPI backend so `GOOGLE_PLACES_API_KEY` stays server-side):
  - `emergency_centers` → Places `type=hospital`, `keyword=emergency`
  - `blood_banks` → Places `keyword=blood bank`, `type=health`
  - `pharmacies` → Places `type=pharmacy`
- **Redis Cache (TTL: 1 hour / 3600s)**:
  - Coordinates are quantized to 3 decimal places (~110m grid) and keyed by `nearby:{category}:{lat_grid}:{lon_grid}:{radius_meters}` to share cache hits across nearby queries and sharply reduce Google Places API billing costs.
  - Default search radius is **5 km** (`5000` m), adjustable (`2 km`, `5 km`, `10 km`, `25 km`).

## 2. UI & Interactions
- **NearbyScreen (`/nearby`)**:
  - Top category tabs: **Emergency Centers**, **Blood Banks**, **Pharmacies**.
  - Map + List toggle plus interactive pin map showing user position and color-coded markers positioned by relative bearing/distance, paired with a distance-sorted list of places.
  - Search radius selector (`2 km`..`25 km`).
- **PlaceDetailCard (`place_detail_card.dart`)**:
  - Shows name, formatted distance (`m` / `km`), street address, open-now/hours status, Call phone action (when available), and **Get Directions** button launching Google Maps via `url_launcher`.
