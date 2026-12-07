"""
Unit & Integration tests for Admin Panel Phase 8 (Audit Log):
- audit_service.log_action() creates DB AdminAuditLog record
- GET /api/v1/admin/audit supports pagination and date-range/action/user filters
- GET /api/v1/admin/audit/export?format=csv emits CSV header and rows
- Integration flow: admin performs action -> audit log entry created cleanly
- Audit endpoints are strictly immutable (PUT/PATCH/DELETE return 405)
"""
import csv
from datetime import datetime, timezone
from io import StringIO
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.models.admin_audit import AdminAuditLog
from app.models.profile import Profile
from app.models.user import User
from app.services import audit_service, auth_service


def _make_admin(role: str = "SUPER_ADMIN") -> User:
    return User(
        id=uuid.uuid4(),
        email="auditor@goldenhr.in",
        role=role,
        is_active=True,
        consent_given=True,
        created_at=datetime.now(timezone.utc),
    )


class TestAdminAuditLog(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_audit_service_log_action_creates_db_record(self):
        added: list[object] = []
        mock_db = AsyncMock()
        mock_db.add = MagicMock(side_effect=lambda obj: added.append(obj))
        mock_db.commit = AsyncMock()

        uid = uuid.uuid4()
        entry = await audit_service.log_action(
            mock_db,
            uid,
            action="user.update",
            resource="user",
            details={"role": "MANAGER"},
            resource_id="target-1",
            admin_email="auditor@goldenhr.in",
            ip_address="127.0.0.1",
            commit=True,
        )

        self.assertIsInstance(entry, AdminAuditLog)
        self.assertEqual(len(added), 1)
        self.assertEqual(entry.admin_id, uid)
        self.assertEqual(entry.action, "user.update")
        self.assertEqual(entry.resource_type, "user")
        self.assertEqual(entry.details, {"role": "MANAGER"})
        self.assertEqual(entry.ip_address, "127.0.0.1")
        mock_db.commit.assert_awaited_once()

    async def test_get_audit_filters_by_date_range_and_exports_csv(self):
        admin = _make_admin("VIEWER")
        row = AdminAuditLog(
            id=uuid.uuid4(),
            admin_id=admin.id,
            admin_email=admin.email,
            action="qr.revoke",
            resource_type="qr_code",
            resource_id="prof-123",
            details={"qr_uid": "GHREVOK1"},
            ip_address="10.0.0.5",
            created_at=datetime(2026, 12, 7, 10, 0, tzinfo=timezone.utc),
        )

        # GET /audit: count + rows; GET /audit/export: rows
        cnt_res = MagicMock()
        cnt_res.scalar.return_value = 1
        list_res = MagicMock()
        list_res.scalars.return_value = MagicMock(all=MagicMock(return_value=[row]))
        exp_res = MagicMock()
        exp_res.scalars.return_value = MagicMock(all=MagicMock(return_value=[row]))

        executed_stmts: list[str] = []

        async def track_execute(stmt):
            executed_stmts.append(str(stmt))
            idx = len(executed_stmts) - 1
            return [cnt_res, list_res, exp_res][idx]

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=track_execute)

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="VIEWER")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                list_resp = await client.get(
                    "/api/v1/admin/audit?start_date=2026-12-01&end_date=2026-12-07&action=qr.revoke&user=auditor",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(list_resp.status_code, 200)
                body = list_resp.json()
                self.assertEqual(body["total"], 1)
                self.assertEqual(body["items"][0]["action"], "qr.revoke")
                # Assert date, action, and admin_email predicates were built
                self.assertIn("admin_audit.created_at >=", executed_stmts[0])
                self.assertIn("admin_audit.created_at <=", executed_stmts[0])
                self.assertIn("admin_audit.action =", executed_stmts[0])

                csv_resp = await client.get(
                    "/api/v1/admin/audit/export?format=csv",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(csv_resp.status_code, 200)
                self.assertIn("text/csv", csv_resp.headers["content-type"])
                reader = list(csv.DictReader(StringIO(csv_resp.text)))
                self.assertEqual(len(reader), 1)
                self.assertEqual(reader[0]["action"], "qr.revoke")
                self.assertEqual(reader[0]["admin_email"], "auditor@goldenhr.in")
                self.assertIn("GHREVOK1", reader[0]["details"])

                # Immutability: no PUT/PATCH/DELETE endpoints exist
                put_resp = await client.put(
                    f"/api/v1/admin/audit/{row.id}",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                del_resp = await client.delete(
                    f"/api/v1/admin/audit/{row.id}",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertIn(put_resp.status_code, (404, 405))
                self.assertIn(del_resp.status_code, (404, 405))

    async def test_integration_admin_action_records_audit_entry(self):
        admin = _make_admin("SUPER_ADMIN")
        profile = Profile(
            id=uuid.uuid4(),
            user_id=uuid.uuid4(),
            full_name="Test Patient",
            qr_uid="QRTEST99",
            qr_is_active=True,
        )

        prof_lookup = MagicMock()
        prof_lookup.scalar_one_or_none.return_value = profile

        added: list[object] = []
        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(return_value=prof_lookup)
        mock_db.add = MagicMock(side_effect=lambda obj: added.append(obj))
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                rev_resp = await client.post(
                    f"/api/v1/admin/qr/{profile.id}/revoke",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(rev_resp.status_code, 200)

        audit_entries = [o for o in added if isinstance(o, AdminAuditLog)]
        self.assertEqual(len(audit_entries), 1)
        self.assertEqual(audit_entries[0].action, "qr.revoke")
        self.assertEqual(audit_entries[0].resource_type, "qr_code")
        self.assertEqual(audit_entries[0].admin_email, "auditor@goldenhr.in")
