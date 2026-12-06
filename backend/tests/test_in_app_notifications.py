"""
Unit tests for In-App Notification Centre API (Phase 17):
- GET   /api/v1/notifications/inbox returns items sorted descending by created_at + unread filter
- PATCH /api/v1/notifications/inbox/{id}/read & POST /read-all update read status
- POST  /api/v1/notifications/push creates matching InAppNotification records
"""
from datetime import datetime, timedelta, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.in_app_notification import InAppNotification
from app.models.user import User


class _FakeResult:
    def __init__(self, scalar_val=None, list_vals=None):
        self._scalar = scalar_val
        self._list = list_vals or []

    def scalar_one_or_none(self):
        return self._scalar

    def scalars(self):
        class _Scalars:
            def __init__(self, v):
                self._v = v

            def all(self):
                return self._v

        return _Scalars(self._list)


class TestInAppNotificationInboxEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(id=self.user_id, phone="+919876543210", role="user")
        self.added_objects = []

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()
        self.mock_db.add = MagicMock(side_effect=lambda o: self.added_objects.append(o))

        app.dependency_overrides[get_db] = lambda: self.mock_db
        app.dependency_overrides[get_current_user] = lambda: self.user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_inbox_returns_notifications_sorted_by_date_descending(self):
        now = datetime.now(timezone.utc)
        older = InAppNotification(
            id=uuid.uuid4(),
            user_id=self.user_id,
            type="scan_event",
            title="QR Scanned",
            body="Scanned in Bengaluru",
            data={"scan_id": "1"},
            read=True,
            created_at=now - timedelta(hours=2),
        )
        newer = InAppNotification(
            id=uuid.uuid4(),
            user_id=self.user_id,
            type="sos_alert",
            title="SOS Activated",
            body="Emergency contacts alerted",
            data={},
            read=False,
            created_at=now,
        )
        # Deliberately unsorted input to verify descending sort invariant
        self.mock_db.execute = AsyncMock(
            return_value=_FakeResult(list_vals=[older, newer])
        )

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.get("/api/v1/notifications/inbox?page=1&page_size=20")

        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        self.assertEqual(data["total"], 2)
        self.assertEqual(data["unread_count"], 1)
        self.assertEqual(data["items"][0]["id"], str(newer.id))
        self.assertEqual(data["items"][1]["id"], str(older.id))

        # unread_only=true filters out already-read item
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            unread_resp = await client.get("/api/v1/notifications/inbox?unread_only=true")
        self.assertEqual(unread_resp.status_code, 200)
        self.assertEqual(unread_resp.json()["total"], 1)
        self.assertEqual(unread_resp.json()["items"][0]["id"], str(newer.id))

    async def test_mark_as_read_and_read_all_update_status(self):
        notif = InAppNotification(
            id=uuid.uuid4(),
            user_id=self.user_id,
            type="profile_nudge",
            title="Complete Profile",
            body="Add allergies to reach 100%",
            data={},
            read=False,
            created_at=datetime.now(timezone.utc),
        )
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=notif))

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            resp = await client.patch(f"/api/v1/notifications/inbox/{notif.id}/read")

        self.assertEqual(resp.status_code, 200)
        self.assertTrue(resp.json()["read"])
        self.assertTrue(notif.read)

        # Missing ID returns 404
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(scalar_val=None))
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            missing_resp = await client.patch(
                f"/api/v1/notifications/inbox/{uuid.uuid4()}/read"
            )
        self.assertEqual(missing_resp.status_code, 404)

        # Mark all read returns ok
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            all_resp = await client.post("/api/v1/notifications/inbox/read-all")
        self.assertEqual(all_resp.status_code, 200)
        self.assertEqual(all_resp.json()["status"], "ok")

    async def test_push_notification_creates_in_app_notification(self):
        with patch(
            "app.api.v1.notifications.send_enhanced_push",
            new=AsyncMock(return_value=(1, 0)),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.post(
                    "/api/v1/notifications/push",
                    json={
                        "title": "🚨 Emergency QR Scanned",
                        "body": "Scanned near Indiranagar",
                        "category": "emergency_sos",
                        "data": {"scan_id": "abc"},
                    },
                )

        self.assertEqual(resp.status_code, 200)
        created = [o for o in self.added_objects if isinstance(o, InAppNotification)]
        self.assertEqual(len(created), 1)
        self.assertEqual(created[0].user_id, self.user_id)
        self.assertEqual(created[0].type, "sos_alert")
        self.assertEqual(created[0].title, "🚨 Emergency QR Scanned")
        self.assertFalse(created[0].read)
