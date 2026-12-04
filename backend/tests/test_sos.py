"""
Unit tests for Emergency SOS Panic Button API (Phase 9):
- POST /api/v1/sos/trigger creates event with Google Maps link & fans out notifications
- POST /api/v1/sos/cancel within 10s grace period cancels event & sends false alarm alert
- POST /api/v1/sos/cancel after grace period returns HTTP 400
- GET  /api/v1/sos/active returns active SOS status
"""
from datetime import datetime, timedelta, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.emergency_contact import EmergencyContact
from app.models.profile import Profile
from app.models.sos_event import SosEvent
from app.models.user import User


class TestSosEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(
            id=self.user_id,
            phone="+919876543210",
            fcm_token="user-fcm-token",
            role="user",
        )
        self.profile = Profile(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="SOS12345",
            full_name="Arjun Mehta",
        )
        self.contact = EmergencyContact(
            id=uuid.uuid4(),
            user_id=self.user_id,
            name="Meera Mehta",
            relation="Spouse",
            phone="+919900001111",
            whatsapp_enabled=True,
            notify_on_scan=True,
        )

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()

        def mock_add(obj):
            if isinstance(obj, SosEvent) and not obj.id:
                obj.id = uuid.uuid4()

        self.mock_db.add = MagicMock(side_effect=mock_add)
        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_trigger_sos_creates_event_maps_link_and_dispatches_notifications(self):
        contacts_res = MagicMock()
        contacts_res.scalars.return_value.all.return_value = [self.contact]
        fcm_res = MagicMock()
        fcm_res.all.return_value = [("+919900001111", "contact-fcm-tok")]
        self.mock_db.execute.side_effect = [contacts_res, fcm_res]

        with (
            patch("app.api.v1.sos.get_or_create_profile", new=AsyncMock(return_value=self.profile)),
            patch("app.services.notification_service.send_whatsapp", new=AsyncMock(return_value=True)) as mock_wa,
            patch("app.services.notification_service.send_custom_whatsapp", new=AsyncMock(return_value=True)) as mock_cwa,
            patch("app.services.notification_service.send_emergency_contact_fcm", new=AsyncMock(return_value=True)) as mock_cfcm,
            patch("app.services.notification_service.send_fcm_push", new=AsyncMock(return_value=True)) as mock_ufcm,
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.post(
                    "/api/v1/sos/trigger",
                    json={
                        "lat": 12.9716,
                        "lon": 77.5946,
                        "battery_percent": 42,
                    },
                )

        self.assertEqual(resp.status_code, 201)
        data = resp.json()
        self.assertEqual(data["status"], "active")
        self.assertEqual(data["maps_url"], "https://maps.google.com/?q=12.971600,77.594600")
        self.assertEqual(data["battery_percent"], 42)
        self.assertEqual(data["notified_contacts"], 1)
        self.assertGreaterEqual(data["grace_seconds_remaining"], 9)

        # Verify multi-channel notifications dispatched with Google Maps link
        mock_wa.assert_awaited_once()
        self.assertEqual(
            mock_wa.await_args.kwargs["maps_url"],
            "https://maps.google.com/?q=12.971600,77.594600",
        )
        mock_cwa.assert_awaited_once()
        mock_cfcm.assert_awaited_once()
        mock_ufcm.assert_awaited_once()

    async def test_cancel_sos_within_grace_period_marks_cancelled_and_notifies_false_alarm(self):
        active_sos = SosEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            lat=12.9716,
            lon=77.5946,
            status="active",
            triggered_at=datetime.now(timezone.utc) - timedelta(seconds=3),
        )
        sos_res = MagicMock()
        sos_res.scalar_one_or_none.return_value = active_sos
        contacts_res = MagicMock()
        contacts_res.scalars.return_value.all.return_value = [self.contact]
        self.mock_db.execute.side_effect = [sos_res, contacts_res]

        with (
            patch("app.api.v1.sos.get_or_create_profile", new=AsyncMock(return_value=self.profile)),
            patch("app.services.notification_service.send_custom_whatsapp", new=AsyncMock(return_value=True)) as mock_cwa,
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.post(
                    "/api/v1/sos/cancel",
                    json={"sos_event_id": str(active_sos.id)},
                )

        self.assertEqual(resp.status_code, 200)
        body = resp.json()
        self.assertEqual(body["status"], "cancelled")
        self.assertIsNotNone(body["resolved_at"])
        mock_cwa.assert_awaited_once()
        self.assertIn("FALSE ALARM", mock_cwa.await_args.args[1])

    async def test_cancel_sos_after_grace_period_returns_error(self):
        expired_sos = SosEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            lat=12.9716,
            lon=77.5946,
            status="active",
            triggered_at=datetime.now(timezone.utc) - timedelta(seconds=15),
        )
        sos_res = MagicMock()
        sos_res.scalar_one_or_none.return_value = expired_sos
        self.mock_db.execute.return_value = sos_res

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.post(
                "/api/v1/sos/cancel",
                json={"sos_event_id": str(expired_sos.id)},
            )

        self.assertEqual(resp.status_code, 400)
        self.assertIn("grace period expired", resp.json()["detail"].lower())

    async def test_get_active_sos_status(self):
        active_sos = SosEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            lat=19.0760,
            lon=72.8777,
            status="active",
            triggered_at=datetime.now(timezone.utc) - timedelta(seconds=2),
        )
        sos_res = MagicMock()
        sos_res.scalar_one_or_none.return_value = active_sos
        self.mock_db.execute.return_value = sos_res

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.get("/api/v1/sos/active")

        self.assertEqual(resp.status_code, 200)
        self.assertEqual(resp.json()["id"], str(active_sos.id))
        self.assertEqual(resp.json()["status"], "active")

