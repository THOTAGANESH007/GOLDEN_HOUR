"""
Unit & API tests for Admin Panel Phase 6 (Analytics Dashboard):
- GET /api/v1/admin/analytics/overview
- GET /api/v1/admin/analytics/sos-stats
- GET /api/v1/admin/analytics/user-stats
- GET /api/v1/admin/analytics/scan-heatmap
- Redis 5-minute TTL cache hit/miss behavior
- Privacy compliance: zero PII fields returned
"""
from datetime import datetime, timezone
import json
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.models.user import User
from app.services import auth_service


def _make_admin(role: str = "VIEWER") -> User:
    return User(
        id=uuid.uuid4(),
        email="viewer@goldenhr.in",
        role=role,
        is_active=True,
        consent_given=True,
        created_at=datetime.now(timezone.utc),
    )


class TestAdminAnalyticsEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_analytics_endpoints_return_correct_aggregates_without_pii(self):
        admin = _make_admin("VIEWER")
        today_iso = datetime.now(timezone.utc).date().isoformat()

        # overview: 6 scalars + 1 top_qrs .all()
        s1, s2, s3, s4, s5, s6 = (MagicMock() for _ in range(6))
        s1.scalar.return_value = 120
        s2.scalar.return_value = 98
        s3.scalar.return_value = 14
        s4.scalar.return_value = 4
        s5.scalar.return_value = 85
        s6.scalar.return_value = 210
        top_res = MagicMock()
        top_res.all.return_value = [("GHQR0001", 32), ("GHQR0002", 18)]

        # sos-stats: 1 .all()
        sos_rows = MagicMock()
        sos_rows.all.return_value = [(today_iso, 4)]

        # user-stats: 2 scalars + 1 .all()
        u_tot = MagicMock()
        u_tot.scalar.return_value = 120
        u_act = MagicMock()
        u_act.scalar.return_value = 98
        u_reg = MagicMock()
        u_reg.all.return_value = [(today_iso, 3)]

        # scan-heatmap: 1 .all() with two coords rounding to same bucket + 1 distinct
        hm_res = MagicMock()
        hm_res.all.return_value = [
            (12.97161, 77.59461, "Bengaluru"),
            (12.97164, 77.59462, "Bengaluru"),
            (28.6139, 77.2090, "New Delhi"),
        ]

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(
            side_effect=[s1, s2, s3, s4, s5, s6, top_res, sos_rows, u_tot, u_act, u_reg, hm_res]
        )

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="VIEWER")

        with (
            patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)),
            patch("app.api.v1.admin.analytics.get_redis_client", new=AsyncMock(return_value=None)),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                ov = await client.get(
                    "/api/v1/admin/analytics/overview",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(ov.status_code, 200)
                ov_json = ov.json()
                self.assertEqual(ov_json["total_users"], 120)
                self.assertEqual(ov_json["active_users"], 98)
                self.assertEqual(ov_json["sos_today"], 4)
                self.assertEqual(ov_json["active_qrs"], 85)
                self.assertEqual(ov_json["top_scanned_qrs"][0]["qr_uid"], "GHQR0001")
                self.assertNotIn("email", ov_json)
                self.assertNotIn("phone", ov_json)

                sos = await client.get(
                    "/api/v1/admin/analytics/sos-stats?days=7",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(sos.status_code, 200)
                self.assertEqual(sos.json()["total_sos"], 4)
                self.assertEqual(len(sos.json()["series"]), 7)
                self.assertEqual(sos.json()["series"][-1]["count"], 4)

                ustats = await client.get(
                    "/api/v1/admin/analytics/user-stats?days=7",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(ustats.status_code, 200)
                self.assertEqual(ustats.json()["new_in_period"], 3)

                hm = await client.get(
                    "/api/v1/admin/analytics/scan-heatmap?days=30",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(hm.status_code, 200)
                self.assertEqual(hm.json()["total_points"], 2)
                weights = sorted(pt["weight"] for pt in hm.json()["points"])
                self.assertEqual(weights, [1, 2])

    async def test_redis_cache_returns_cached_data_within_ttl(self):
        admin = _make_admin("SUPER_ADMIN")
        cached_overview = {
            "total_users": 500,
            "active_users": 450,
            "new_registrations_7d": 25,
            "sos_today": 2,
            "active_qrs": 390,
            "total_scans_30d": 1200,
            "top_scanned_qrs": [{"qr_uid": "CACHEDQR", "scan_count": 40}],
            "cached": False,
        }

        mock_redis = AsyncMock()
        mock_redis.get = AsyncMock(return_value=json.dumps(cached_overview))
        mock_redis.aclose = AsyncMock()

        mock_db = AsyncMock()
        # Should NEVER execute DB queries on a cache hit
        mock_db.execute = AsyncMock(side_effect=AssertionError("DB queried on cache hit"))

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with (
            patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)),
            patch("app.api.v1.admin.analytics.get_redis_client", new=AsyncMock(return_value=mock_redis)),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res = await client.get(
                    "/api/v1/admin/analytics/overview",
                    headers={"Authorization": f"Bearer {tok}"},
                )

        self.assertEqual(res.status_code, 200)
        body = res.json()
        self.assertTrue(body["cached"])
        self.assertEqual(body["total_users"], 500)
        self.assertEqual(body["top_scanned_qrs"][0]["qr_uid"], "CACHEDQR")
