"""
Unit and endpoint tests for Wearable Integration (Phase 1):
- POST /api/v1/wearable/register
- GET /api/v1/wearable/devices
- GET /api/v1/wearable/profile-summary
- POST /api/v1/wearable/sos
- send_wearable_data_push (data-only FCM)
"""
import unittest
import uuid
from datetime import datetime, timezone
from unittest.mock import AsyncMock, MagicMock, patch
from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.emergency_contact import EmergencyContact
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.models.wearable_device import WearableDevice
from app.services.notification_service import send_wearable_data_push


class TestWearableEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.transport = ASGITransport(app=app)
        self.user_id = uuid.uuid4()
        self.mock_user = User(
            id=self.user_id,
            phone="+919876543210",
            fcm_token="phone-fcm-token-123",
        )
        now = datetime.now(timezone.utc)
        self.mock_profile = Profile(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="WEAR1234",
            qr_is_active=True,
            full_name="Ananya Sharma",
            blood_group="O+",
            allergies=["Penicillin", "Peanuts"],
            chronic_conditions=["Asthma"],
            show_name=True,
            created_at=now,
            updated_at=now,
        )
        self.mock_contact = EmergencyContact(
            id=uuid.uuid4(),
            user_id=self.user_id,
            name="Rohan Sharma",
            relation="Spouse",
            phone="+919811122233",
            whatsapp_enabled=True,
            notify_on_scan=True,
            sort_order=0,
        )
        self.mock_device = WearableDevice(
            id=uuid.uuid4(),
            user_id=self.user_id,
            token="wearos-fcm-token-xyz",
            platform="wear_os",
            device_name="Pixel Watch 3",
            is_active=True,
            registered_at=now,
            last_seen_at=now,
        )

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()
        self.mock_db.delete = AsyncMock()

        def mock_add(obj):
            if isinstance(obj, WearableDevice) and not obj.id:
                obj.id = uuid.uuid4()

        self.mock_db.add = MagicMock(side_effect=mock_add)
        self.mock_db.refresh = AsyncMock()

        async def override_get_db():
            yield self.mock_db

        async def override_get_current_user():
            return self.mock_user

        app.dependency_overrides[get_db] = override_get_db
        app.dependency_overrides[get_current_user] = override_get_current_user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()
        from app.database import engine
        await engine.dispose()

    async def test_register_wearable_stores_token(self):
        res_empty = MagicMock()
        res_empty.scalar_one_or_none.return_value = None
        self.mock_db.execute.return_value = res_empty

        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            response = await client.post(
                "/api/v1/wearable/register",
                json={
                    "token": "wearos-token-new-1234",
                    "platform": "wear_os",
                    "device_name": "Galaxy Watch 6",
                },
            )
            self.assertEqual(response.status_code, 201)
            data = response.json()
            self.assertEqual(data["token"], "wearos-token-new-1234")
            self.assertEqual(data["platform"], "wear_os")
            self.assertEqual(data["device_name"], "Galaxy Watch 6")
            self.assertTrue(data["is_active"])
            self.mock_db.add.assert_called_once()
            self.mock_db.commit.assert_awaited_once()

    async def test_profile_summary_returns_minimal_fields(self):
        res_profile = MagicMock()
        res_profile.scalar_one_or_none.return_value = self.mock_profile

        res_contacts = MagicMock()
        scalars_contacts = MagicMock()
        scalars_contacts.all.return_value = [self.mock_contact]
        res_contacts.scalars.return_value = scalars_contacts

        self.mock_db.execute.side_effect = [res_profile, res_contacts]

        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            response = await client.get("/api/v1/wearable/profile-summary")
            self.assertEqual(response.status_code, 200)
            data = response.json()
            self.assertEqual(data["qr_uid"], "WEAR1234")
            self.assertEqual(data["blood_group"], "O+")
            self.assertEqual(data["allergies"], ["Penicillin", "Peanuts"])
            self.assertEqual(data["primary_contact_name"], "Rohan Sharma")
            self.assertEqual(data["primary_contact_phone"], "+919811122233")
            # Ensure sensitive full profile fields are omitted
            self.assertNotIn("chronic_conditions", data)
            self.assertNotIn("medications", data)
            self.assertNotIn("past_surgeries", data)

    @patch("app.api.v1.wearable.send_wearable_data_push", new_callable=AsyncMock)
    @patch("app.tasks.notification_tasks.notify_emergency_contacts")
    @patch("app.services.qr_service.log_scan_event", new_callable=AsyncMock)
    async def test_wearable_sos_triggers_pipeline(
        self,
        mock_log_scan,
        mock_celery_task,
        mock_wearable_push,
    ):
        now = datetime.now(timezone.utc)
        mock_scan = ScanEvent(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="WEAR1234",
            scanned_at=now,
            latitude=12.9716,
            longitude=77.5946,
            google_maps_url="https://www.google.com/maps?q=12.9716,77.5946",
            location_area="Bengaluru",
            notification_suppressed=False,
        )
        mock_log_scan.return_value = mock_scan
        mock_wearable_push.return_value = (1, 0)

        res_profile = MagicMock()
        res_profile.scalar_one_or_none.return_value = self.mock_profile

        res_contacts = MagicMock()
        sc_contacts = MagicMock()
        sc_contacts.all.return_value = [self.mock_contact]
        res_contacts.scalars.return_value = sc_contacts

        res_fcm = MagicMock()
        res_fcm.all.return_value = [("+919811122233", "contact-fcm-token")]

        res_wearables = MagicMock()
        sc_wearables = MagicMock()
        sc_wearables.all.return_value = ["wearos-fcm-token-xyz"]
        res_wearables.scalars.return_value = sc_wearables

        self.mock_db.execute.side_effect = [
            res_profile,
            res_contacts,
            res_fcm,
            res_wearables,
        ]

        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            response = await client.post(
                "/api/v1/wearable/sos",
                json={
                    "latitude": 12.9716,
                    "longitude": 77.5946,
                    "trigger_source": "hardware_button",
                },
            )
            self.assertEqual(response.status_code, 201)
            data = response.json()
            self.assertEqual(data["status"], "sos_triggered")
            self.assertEqual(data["qr_uid"], "WEAR1234")
            self.assertEqual(data["notified_contacts"], 1)
            self.assertEqual(data["wearable_sync_sent"], 1)
            mock_celery_task.delay.assert_called_once()
            mock_wearable_push.assert_awaited_once()

    async def test_send_wearable_data_push_simulated(self):
        success, failure = await send_wearable_data_push(
            wearable_tokens=["wear-token-1"],
            event_type="wearable_sync",
            payload={"qr_uid": "WEAR1234"},
        )
        self.assertEqual(success + failure, 1)


if __name__ == "__main__":
    unittest.main()

