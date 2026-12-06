"""
Unit tests for Insurance & Privacy Visibility (Phase 15):
- PUT /api/v1/profile/me saves & returns insurance_info
- PATCH /api/v1/profile/me/privacy updates show_insurance
- GET /api/v1/qr/public/{uid} exposes insurance_info only when show_insurance=True
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User


class _FakeResult:
    def __init__(self, scalar_val=None, list_vals=None):
        self._scalar = scalar_val
        self._list = list_vals or []

    def scalar_one_or_none(self):
        return self._scalar

    def all(self):
        return self._list

    def scalars(self):
        class _Scalars:
            def __init__(self, v):
                self._v = v

            def all(self):
                return self._v

        return _Scalars(self._list)


class TestInsuranceEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(id=self.user_id, phone="+919876543210", role="user")
        now = datetime.now(timezone.utc)
        self.profile = Profile(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="INS12345",
            qr_is_active=True,
            full_name="Karthik Verma",
            blood_group="B+",
            is_organ_donor=False,
            show_name=True,
            show_dob=True,
            show_photo=True,
            show_insurance=True,
            wizard_completed=True,
            created_at=now,
            updated_at=now,
        )
        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.refresh = AsyncMock()
        self.mock_db.add = MagicMock()

        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_insurance_saves_and_retrieves_on_profile(self):
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=self.profile))

        payload = {
            "insurance_info": {
                "provider_name": "Star Health Insurance",
                "policy_number": "SH-8842-9910",
                "group_number": "CORP-42",
                "valid_until": "2028-12-31",
                "holder_name": "Karthik Verma",
            }
        }
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            put_resp = await client.put("/api/v1/profile/me", json=payload)

        self.assertEqual(put_resp.status_code, 200)
        data = put_resp.json()
        self.assertEqual(
            data["insurance_info"]["provider_name"], "Star Health Insurance"
        )
        self.assertEqual(data["insurance_info"]["policy_number"], "SH-8842-9910")
        self.assertEqual(data["insurance_info"]["group_number"], "CORP-42")
        self.assertTrue(data["show_insurance"])

    async def test_public_qr_endpoint_respects_show_insurance_toggle(self):
        self.profile.insurance_info = {
            "provider_name": "Star Health Insurance",
            "policy_number": "SH-8842-9910",
            "group_number": "CORP-42",
            "valid_until": "2028-12-31",
            "holder_name": "Karthik Verma",
        }
        scan_event = ScanEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="INS12345",
            scanned_at=datetime.now(timezone.utc),
        )

        # 1. With show_insurance=True -> insurance_info present
        self.profile.show_insurance = True
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(list_vals=[]))
        with (
            patch("app.services.qr_service.get_profile_by_uid", new=AsyncMock(return_value=self.profile)),
            patch("app.services.qr_service.is_duplicate_scan", new=AsyncMock(return_value=True)),
            patch("app.services.qr_service.log_scan_event", new=AsyncMock(return_value=scan_event)),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                r_visible = await client.get("/api/v1/qr/public/INS12345")

        self.assertEqual(r_visible.status_code, 200)
        self.assertEqual(
            r_visible.json()["insurance_info"]["policy_number"],
            "SH-8842-9910",
        )

        # 2. Toggle privacy show_insurance=False via PATCH /profile/me/privacy
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=self.profile))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            priv_resp = await client.patch(
                "/api/v1/profile/me/privacy",
                json={"show_insurance": False},
            )
        self.assertEqual(priv_resp.status_code, 200)
        self.assertFalse(priv_resp.json()["show_insurance"])

        # 3. Subsequent public QR scan hides insurance_info
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(list_vals=[]))
        with (
            patch("app.services.qr_service.get_profile_by_uid", new=AsyncMock(return_value=self.profile)),
            patch("app.services.qr_service.is_duplicate_scan", new=AsyncMock(return_value=True)),
            patch("app.services.qr_service.log_scan_event", new=AsyncMock(return_value=scan_event)),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                r_hidden = await client.get("/api/v1/qr/public/INS12345")

        self.assertEqual(r_hidden.status_code, 200)
        self.assertIsNone(r_hidden.json()["insurance_info"])
