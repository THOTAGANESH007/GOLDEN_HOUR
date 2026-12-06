"""
Unit & API tests for Admin Panel Phase 5 (Notification Engine):
- Push input validation (title required, at least one target)
- Push calls send_enhanced_push, logs to admin_audit + admin_notifications + in-app inbox
- Rate limiter blocks > 100 notifications/hour per admin with HTTP 429
- History & single notification detail endpoints
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.api.v1.admin.notifications import reset_admin_notification_rate_limit
from app.database import get_db
from app.main import app
from app.models.admin_audit import AdminAuditLog
from app.models.admin_notification_log import AdminNotificationLog
from app.models.in_app_notification import InAppNotification
from app.models.user import User
from app.services import auth_service


def _make_admin(role: str = "SUPER_ADMIN") -> User:
    return User(
        id=uuid.uuid4(),
        email="admin@goldenhr.in",
        role=role,
        is_active=True,
        consent_given=True,
        created_at=datetime.now(timezone.utc),
    )


class TestAdminNotificationsEndpoints(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        reset_admin_notification_rate_limit()

    async def asyncTearDown(self):
        reset_admin_notification_rate_limit()
        app.dependency_overrides.clear()

    async def test_push_validates_title_and_target(self):
        admin = _make_admin("MANAGER")
        mock_db = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="MANAGER")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                missing_title = await client.post(
                    "/api/v1/admin/notifications/push",
                    json={"title": "   ", "body": "Hello", "broadcast_all": True},
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(missing_title.status_code, 422)

                missing_target = await client.post(
                    "/api/v1/admin/notifications/push",
                    json={"title": "System Alert", "body": "Maintenance at 02:00"},
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(missing_target.status_code, 422)

    async def test_push_calls_fcm_service_and_logs_audit_and_history(self):
        admin = _make_admin("SUPER_ADMIN")
        u1 = User(
            id=uuid.uuid4(),
            email="u1@goldenhr.in",
            role="user",
            is_active=True,
            fcm_token="fcm-token-1",
        )
        u2 = User(
            id=uuid.uuid4(),
            email="u2@goldenhr.in",
            role="user",
            is_active=True,
            fcm_token="fcm-token-2",
        )

        recipients_res = MagicMock()
        recipients_res.scalars.return_value = MagicMock(all=MagicMock(return_value=[u1, u2]))

        added_objects: list[object] = []
        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(return_value=recipients_res)
        mock_db.add = MagicMock(side_effect=lambda obj: added_objects.append(obj))
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with (
            patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)),
            patch(
                "app.api.v1.admin.notifications.send_enhanced_push",
                new=AsyncMock(return_value=(2, 0)),
            ) as mock_push,
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res = await client.post(
                    "/api/v1/admin/notifications/push",
                    json={
                        "title": "Monsoon Safety Advisory",
                        "body": "Keep your ICE contacts verified.",
                        "category": "safety_tip",
                        "target_user_ids": [str(u1.id), str(u2.id)],
                    },
                    headers={"Authorization": f"Bearer {tok}"},
                )

        self.assertEqual(res.status_code, 201)
        data = res.json()
        self.assertEqual(data["delivery_status"], "sent")
        self.assertEqual(data["target_count"], 2)
        self.assertEqual(data["sent_count"], 2)
        self.assertEqual(data["failed_count"], 0)

        mock_push.assert_awaited_once_with(
            fcm_tokens=["fcm-token-1", "fcm-token-2"],
            title="Monsoon Safety Advisory",
            body="Keep your ICE contacts verified.",
            category="safety_tip",
            custom_data={"source": "admin_panel"},
        )

        inbox_rows = [o for o in added_objects if isinstance(o, InAppNotification)]
        log_rows = [o for o in added_objects if isinstance(o, AdminNotificationLog)]
        audit_rows = [o for o in added_objects if isinstance(o, AdminAuditLog)]
        self.assertEqual(len(inbox_rows), 2)
        self.assertEqual(len(log_rows), 1)
        self.assertEqual(len(audit_rows), 1)
        self.assertEqual(audit_rows[0].action, "notification.push")
        self.assertEqual(audit_rows[0].resource_id, str(log_rows[0].id))

    async def test_rate_limiter_blocks_excess_requests_and_history_detail_work(self):
        admin = _make_admin("SUPER_ADMIN")
        target = User(
            id=uuid.uuid4(),
            email="u1@goldenhr.in",
            role="user",
            is_active=True,
            fcm_token="fcm-token-x",
        )

        # Simulate 100 previous dispatches for this admin within the hour, then the 101st fails
        from app.api.v1.admin.notifications import enforce_admin_notification_rate_limit

        enforce_admin_notification_rate_limit(admin.id, count=100)

        recipients_res = MagicMock()
        recipients_res.scalars.return_value = MagicMock(all=MagicMock(return_value=[target]))

        log_row = AdminNotificationLog(
            id=uuid.uuid4(),
            admin_id=admin.id,
            title="Logged Alert",
            body="Test body",
            category="system_update",
            recipient_user_ids=[str(target.id)],
            broadcast_all=False,
            target_count=1,
            sent_count=1,
            failed_count=0,
            delivery_status="sent",
            created_at=datetime.now(timezone.utc),
        )
        hist_count = MagicMock()
        hist_count.scalar.return_value = 1
        hist_rows = MagicMock()
        hist_rows.scalars.return_value = MagicMock(all=MagicMock(return_value=[log_row]))
        det_res = MagicMock()
        det_res.scalar_one_or_none.return_value = log_row

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[recipients_res, hist_count, hist_rows, det_res])
        mock_db.add = MagicMock()
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                blocked = await client.post(
                    "/api/v1/admin/notifications/push",
                    json={
                        "title": "Over Limit",
                        "body": "Should be rate limited",
                        "target_user_ids": [str(target.id)],
                    },
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(blocked.status_code, 429)

                hist = await client.get(
                    "/api/v1/admin/notifications/history",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(hist.status_code, 200)
                self.assertEqual(hist.json()["total"], 1)
                self.assertEqual(hist.json()["items"][0]["title"], "Logged Alert")

                det = await client.get(
                    f"/api/v1/admin/notifications/{log_row.id}",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(det.status_code, 200)
                self.assertEqual(det.json()["delivery_status"], "sent")
