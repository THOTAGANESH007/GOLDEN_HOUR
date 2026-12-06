"""
Nearby Emergency Services, Blood Banks & Pharmacies service (Phase 13).
Proxies Google Places Nearby Search API with 1-hour Redis caching and
Haversine distance sorting.
"""
import json
import logging
import time
from typing import Any

import httpx

from app.config import get_settings
from app.schemas.nearby import NearbyCategory, NearbyPlace, NearbyPlacesResponse
from app.services.location_service import calculate_haversine_distance_meters

logger = logging.getLogger(__name__)
settings = get_settings()

NEARBY_CACHE_TTL_SECONDS = 3600  # 1 hour
GOOGLE_PLACES_NEARBY_URL = (
    "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
)

# In-memory fallback cache when Redis is unavailable locally or in tests:
# key -> (expires_at_epoch, list_of_place_dicts)
_in_memory_cache: dict[str, tuple[float, list[dict[str, Any]]]] = {}


async def _get_redis_client():
    try:
        import redis.asyncio as aioredis

        client = aioredis.from_url(
            settings.redis_url,
            decode_responses=True,
            socket_timeout=2,
            socket_connect_timeout=2,
        )
        await client.ping()
        return client
    except Exception:
        return None


def build_cache_key(
    category: NearbyCategory,
    lat: float,
    lon: float,
    radius_meters: int,
) -> str:
    return f"nearby:{category}:{round(lat, 3)}:{round(lon, 3)}:{radius_meters}"


def _places_params(category: NearbyCategory) -> dict[str, str]:
    if category == "emergency_centers":
        return {"type": "hospital", "keyword": "emergency hospital"}
    if category == "blood_banks":
        return {"type": "health", "keyword": "blood bank"}
    return {"type": "pharmacy"}


def _fallback_places(
    category: NearbyCategory,
    lat: float,
    lon: float,
) -> list[dict[str, Any]]:
    """Curated local sample coordinates when GOOGLE_PLACES_API_KEY is unset."""
    templates = {
        "emergency_centers": [
            ("City Trauma & Emergency Center", 0.008, 0.006, "+91-108", True, "Open 24 hours", 4.6),
            ("Metro General Hospital Casualty", -0.014, 0.011, "+91-102", True, "Open 24 hours", 4.4),
        ],
        "blood_banks": [
            ("Red Cross Regional Blood Bank", 0.006, -0.007, "+91-1910", True, "Open 24 hours", 4.7),
            ("Lifeline Voluntary Blood Center", -0.012, -0.009, "+91-80-22223333", False, "08:00 - 20:00", 4.5),
        ],
        "pharmacies": [
            ("24x7 Apollo Care Pharmacy", 0.004, 0.003, "+91-80-40404040", True, "Open 24 hours", 4.5),
            ("MedPlus Emergency Chemist", -0.009, 0.005, "+91-80-41414141", True, "07:00 - 23:00", 4.3),
        ],
    }
    raw: list[dict[str, Any]] = []
    for idx, (name, d_lat, d_lon, phone, open_now, hours, rating) in enumerate(
        templates[category], start=1
    ):
        raw.append(
            {
                "place_id": f"fallback-{category}-{idx}",
                "name": name,
                "vicinity": "Near your current GPS coordinates",
                "geometry": {"location": {"lat": lat + d_lat, "lng": lon + d_lon}},
                "formatted_phone_number": phone,
                "opening_hours": {"open_now": open_now, "weekday_text": [hours]},
                "rating": rating,
            }
        )
    return raw


async def _fetch_google_places_raw(
    category: NearbyCategory,
    lat: float,
    lon: float,
    radius_meters: int,
) -> tuple[list[dict[str, Any]], str]:
    api_key = settings.google_places_api_key.strip()
    if not api_key:
        logger.info("GOOGLE_PLACES_API_KEY not configured; returning fallback places")
        return _fallback_places(category, lat, lon), "fallback"

    params = {
        "location": f"{lat},{lon}",
        "radius": str(radius_meters),
        "key": api_key,
        **_places_params(category),
    }
    async with httpx.AsyncClient(timeout=8.0) as client:
        resp = await client.get(GOOGLE_PLACES_NEARBY_URL, params=params)
        resp.raise_for_status()
        payload = resp.json()

    results = payload.get("results", [])
    return results if isinstance(results, list) else [], "google_places"


def _normalize_and_sort(
    raw_results: list[dict[str, Any]],
    category: NearbyCategory,
    origin_lat: float,
    origin_lon: float,
) -> list[NearbyPlace]:
    places: list[NearbyPlace] = []
    for item in raw_results:
        loc = item.get("geometry", {}).get("location", {})
        if "lat" not in loc or "lng" not in loc:
            continue
        p_lat = float(loc["lat"])
        p_lon = float(loc["lng"])
        dist = calculate_haversine_distance_meters(origin_lat, origin_lon, p_lat, p_lon)
        hours_info = item.get("opening_hours") or {}
        weekday_text = hours_info.get("weekday_text") or []
        places.append(
            NearbyPlace(
                place_id=str(item.get("place_id") or f"{p_lat},{p_lon}"),
                name=str(item.get("name") or "Medical Facility"),
                category=category,
                address=str(
                    item.get("vicinity")
                    or item.get("formatted_address")
                    or "Address unavailable"
                ),
                latitude=p_lat,
                longitude=p_lon,
                distance_meters=dist,
                phone=item.get("formatted_phone_number"),
                open_now=hours_info.get("open_now"),
                opening_hours=weekday_text[0] if weekday_text else None,
                rating=(
                    float(item["rating"]) if item.get("rating") is not None else None
                ),
                maps_url=f"https://www.google.com/maps/dir/?api=1&destination={p_lat},{p_lon}",
            )
        )

    places.sort(key=lambda p: p.distance_meters)
    return places


async def find_nearby_places(
    category: NearbyCategory,
    lat: float,
    lon: float,
    radius_meters: int = 5000,
) -> NearbyPlacesResponse:
    cache_key = build_cache_key(category, lat, lon, radius_meters)
    now_epoch = time.time()

    # 1. Try Redis cache first (1 hour TTL)
    redis_client = await _get_redis_client()
    if redis_client:
        try:
            cached_raw = await redis_client.get(cache_key)
            if cached_raw:
                cached_items = json.loads(cached_raw)
                places = _normalize_and_sort(cached_items, category, lat, lon)
                return NearbyPlacesResponse(
                    category=category,
                    latitude=lat,
                    longitude=lon,
                    radius_meters=radius_meters,
                    cached=True,
                    source="cache",
                    places=places,
                )
        except Exception as exc:
            logger.debug("Redis read error for %s: %s", cache_key, exc)

    # 2. Check in-memory TTL fallback cache
    mem_entry = _in_memory_cache.get(cache_key)
    if mem_entry and mem_entry[0] > now_epoch:
        places = _normalize_and_sort(mem_entry[1], category, lat, lon)
        if redis_client:
            await redis_client.aclose()
        return NearbyPlacesResponse(
            category=category,
            latitude=lat,
            longitude=lon,
            radius_meters=radius_meters,
            cached=True,
            source="cache",
            places=places,
        )

    # 3. Fetch fresh results from Google Places API (or fallback when key empty)
    raw_results, source = await _fetch_google_places_raw(
        category, lat, lon, radius_meters
    )
    places = _normalize_and_sort(raw_results, category, lat, lon)

    # Store in Redis & in-memory cache (1 hour TTL)
    if raw_results:
        _in_memory_cache[cache_key] = (
            now_epoch + NEARBY_CACHE_TTL_SECONDS,
            raw_results,
        )
        if redis_client:
            try:
                await redis_client.setex(
                    cache_key,
                    NEARBY_CACHE_TTL_SECONDS,
                    json.dumps(raw_results),
                )
            except Exception as exc:
                logger.debug("Redis write error for %s: %s", cache_key, exc)

    if redis_client:
        await redis_client.aclose()

    return NearbyPlacesResponse(
        category=category,
        latitude=lat,
        longitude=lon,
        radius_meters=radius_meters,
        cached=False,
        source=source,  # type: ignore[arg-type]
        places=places,
    )
