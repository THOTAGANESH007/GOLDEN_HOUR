"""
Unit tests for Nearby Emergency Services & Blood Banks Finder API (Phase 13):
- Returns places strictly sorted ascending by distance_meters
- Redis cache stores raw results with 1-hour TTL (3600s) and returns cached results without calling Places API again
"""
import json
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.user import User
from app.services import nearby_service


class TestNearbyEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user = User(id=uuid.uuid4(), phone="+919876543210", role="user")
        app.dependency_overrides[get_current_user] = lambda: self.user
        nearby_service._in_memory_cache.clear()

    async def asyncTearDown(self):
        app.dependency_overrides.clear()
        nearby_service._in_memory_cache.clear()

    async def test_nearby_endpoints_return_places_sorted_by_distance(self):
        # Farther place appears first in raw Places payload; backend must sort nearest first!
        raw_places = [
            {
                "place_id": "far-hosp",
                "name": "Far Trauma Center",
                "vicinity": "Far Road",
                "geometry": {"location": {"lat": 13.02, "lng": 77.64}},
                "opening_hours": {"open_now": True, "weekday_text": ["24 hours"]},
                "rating": 4.2,
            },
            {
                "place_id": "near-hosp",
                "name": "St. Martha's Emergency",
                "vicinity": "MG Road",
                "geometry": {"location": {"lat": 12.972, "lng": 77.595}},
                "formatted_phone_number": "+91-80-22220000",
                "opening_hours": {"open_now": True, "weekday_text": ["Open 24 hours"]},
                "rating": 4.8,
            },
        ]

        mock_fetch = AsyncMock(return_value=(raw_places, "google_places"))
        with (
            patch.object(nearby_service, "_get_redis_client", new=AsyncMock(return_value=None)),
            patch.object(nearby_service, "_fetch_google_places_raw", new=mock_fetch),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.get(
                    "/api/v1/nearby/emergency-centers?lat=12.9716&lon=77.5946&radius=5000"
                )

        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        self.assertEqual(data["category"], "emergency_centers")
        self.assertEqual(data["radius_meters"], 5000)
        self.assertFalse(data["cached"])
        self.assertEqual(len(data["places"]), 2)
        self.assertEqual(data["places"][0]["place_id"], "near-hosp")
        self.assertEqual(data["places"][1]["place_id"], "far-hosp")
        self.assertLess(
            data["places"][0]["distance_meters"],
            data["places"][1]["distance_meters"],
        )

    async def test_redis_cache_returns_cached_results_within_ttl(self):
        raw_banks = [
            {
                "place_id": "bb-1",
                "name": "Rotary Blood Bank",
                "vicinity": "Indiranagar",
                "geometry": {"location": {"lat": 12.978, "lng": 77.640}},
                "opening_hours": {"open_now": True},
            }
        ]
        redis_store: dict[str, str] = {}
        setex_calls: list[tuple[str, int]] = []

        class _FakeRedis:
            async def get(self, key: str):
                return redis_store.get(key)

            async def setex(self, key: str, ttl: int, val: str):
                setex_calls.append((key, ttl))
                redis_store[key] = val

            async def aclose(self):
                return None

        fake_redis = _FakeRedis()
        mock_fetch = AsyncMock(return_value=(raw_banks, "google_places"))

        with (
            patch.object(nearby_service, "_get_redis_client", new=AsyncMock(return_value=fake_redis)),
            patch.object(nearby_service, "_fetch_google_places_raw", new=mock_fetch),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                # 1st call populates Redis with 3600s TTL
                r1 = await client.get(
                    "/api/v1/nearby/blood-banks?lat=12.9716&lon=77.5946&radius=5000"
                )
                # 2nd call hits Redis cache without invoking Google Places API again
                r2 = await client.get(
                    "/api/v1/nearby/blood-banks?lat=12.9716&lon=77.5946&radius=5000"
                )

        self.assertEqual(r1.status_code, 200)
        self.assertFalse(r1.json()["cached"])
        self.assertEqual(len(setex_calls), 1)
        self.assertEqual(setex_calls[0][1], 3600)

        self.assertEqual(r2.status_code, 200)
        self.assertTrue(r2.json()["cached"])
        self.assertEqual(r2.json()["source"], "cache")
        self.assertEqual(r2.json()["places"][0]["name"], "Rotary Blood Bank")
        mock_fetch.assert_awaited_once()

        # Also check pharmacies route works cleanly
        with patch.object(
            nearby_service, "_fetch_google_places_raw", new=AsyncMock(return_value=([], "google_places"))
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                r3 = await client.get("/api/v1/nearby/pharmacies?lat=12.9716&lon=77.5946")
        self.assertEqual(r3.status_code, 200)
        self.assertEqual(r3.json()["category"], "pharmacies")
