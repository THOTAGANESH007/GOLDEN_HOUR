"""
Unit tests for Medication Reminders API (Phase 11):
- GET    /api/v1/reminders
- POST   /api/v1/reminders
- PUT    /api/v1/reminders/{id}
- DELETE /api/v1/reminders/{id}
- POST   /api/v1/reminders/{id}/log
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.medication_reminder import MedicationReminder, MedicationReminderLog
from app.models.user import User


class _FakeResult:
    def __init__(self, scalar_val=None, list_vals=None):
        self._scalar = scalar_val
        self._list = list_vals or []

    def scalar_one_or_none(self):
        return self._scalar

    def scalars(self):
        class _Scalars:
            def __init__(self, vals):
                self._vals = vals

            def all(self):
                return self._vals

        return _Scalars(self._list)


class TestMedicationReminderEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(
            id=self.user_id,
            phone="+919876543210",
            role="user",
        )
        self.added_objects = []
        self.deleted_objects = []

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()

        def _track_add(obj):
            self.added_objects.append(obj)

        async def _track_delete(obj):
            self.deleted_objects.append(obj)

        self.mock_db.add = MagicMock(side_effect=_track_add)
        self.mock_db.delete = AsyncMock(side_effect=_track_delete)

        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    def _sample_reminder(self, reminder_id: uuid.UUID | None = None) -> MedicationReminder:
        now = datetime.now(timezone.utc)
        return MedicationReminder(
            id=reminder_id or uuid.uuid4(),
            user_id=self.user_id,
            medication_name="Metformin",
            dosage="500mg",
            times=["08:00", "20:00"],
            days=[1, 2, 3, 4, 5, 6, 7],
            snooze_minutes=15,
            is_active=True,
            created_at=now,
            updated_at=now,
            logs=[],
        )

    async def test_create_list_update_delete_reminder_crud(self):
        # 1. POST create
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            create_resp = await client.post(
                "/api/v1/reminders",
                json={
                    "medication_name": "Metformin",
                    "dosage": "500mg",
                    "times": ["20:00", "08:00"],
                    "days": [1, 3, 5],
                    "snooze_minutes": 15,
                },
            )
        self.assertEqual(create_resp.status_code, 201)
        created_data = create_resp.json()
        self.assertEqual(created_data["medication_name"], "Metformin")
        self.assertEqual(created_data["times"], ["08:00", "20:00"])
        self.assertEqual(created_data["days"], [1, 3, 5])
        self.assertEqual(created_data["snooze_minutes"], 15)
        self.assertTrue(created_data["is_active"])

        # Invalid time returns 422
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            bad_resp = await client.post(
                "/api/v1/reminders",
                json={"medication_name": "Metformin", "times": ["25:99"]},
            )
        self.assertEqual(bad_resp.status_code, 422)

        # 2. GET list
        existing = self._sample_reminder()
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(list_vals=[existing]))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            list_resp = await client.get("/api/v1/reminders")
        self.assertEqual(list_resp.status_code, 200)
        listed = list_resp.json()
        self.assertEqual(len(listed), 1)
        self.assertEqual(listed[0]["id"], str(existing.id))

        # 3. PUT update
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=existing))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            put_resp = await client.put(
                f"/api/v1/reminders/{existing.id}",
                json={
                    "times": ["09:00"],
                    "snooze_minutes": 30,
                    "is_active": False,
                },
            )
        self.assertEqual(put_resp.status_code, 200)
        updated = put_resp.json()
        self.assertEqual(updated["times"], ["09:00"])
        self.assertEqual(updated["snooze_minutes"], 30)
        self.assertFalse(updated["is_active"])

        # 4. DELETE
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=existing))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            del_resp = await client.delete(f"/api/v1/reminders/{existing.id}")
        self.assertEqual(del_resp.status_code, 204)
        self.assertIn(existing, self.deleted_objects)

    async def test_adherence_log_records_timestamp_and_rejects_missing(self):
        existing = self._sample_reminder()
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=existing))

        before = datetime.now(timezone.utc)
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            resp = await client.post(
                f"/api/v1/reminders/{existing.id}/log",
                json={
                    "status": "taken",
                    "scheduled_time": "08:00",
                    "notes": "Taken with breakfast",
                },
            )
        after = datetime.now(timezone.utc)

        self.assertEqual(resp.status_code, 201)
        data = resp.json()
        self.assertEqual(data["reminder_id"], str(existing.id))
        self.assertEqual(data["status"], "taken")
        self.assertEqual(data["scheduled_time"], "08:00")
        self.assertEqual(data["notes"], "Taken with breakfast")

        recorded_at = datetime.fromisoformat(data["taken_at"])
        self.assertGreaterEqual(recorded_at, before)
        self.assertLessEqual(recorded_at, after)

        created_logs = [o for o in self.added_objects if isinstance(o, MedicationReminderLog)]
        self.assertEqual(len(created_logs), 1)
        self.assertEqual(created_logs[0].user_id, self.user_id)

        # Missing / unowned reminder returns 404
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=None))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            missing_resp = await client.post(
                f"/api/v1/reminders/{uuid.uuid4()}/log",
                json={"status": "taken"},
            )
        self.assertEqual(missing_resp.status_code, 404)
