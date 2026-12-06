"""
Unit & API tests for Admin Panel Phase 7 (System Settings & Feature Flags):
- GET /api/v1/admin/settings returns all configured non-secret settings
- PUT /api/v1/admin/settings/{key} updates boolean/int values cleanly & logs audit
- Non-SUPER_ADMIN receives 403 Forbidden
- feature_flags.py returns typed boolean & int values
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.models.admin_audit import AdminAuditLog
from app.models.system_setting import SystemSetting
from app.models.user import User
from app.services import auth_service
from app.services.feature_flags import get_int_setting, is_feature_enabled


def _make_admin(role: str = "SUPER_ADMIN") -> User:
    return User(
        id=uuid.uuid4(),
        email="super@goldenhr.in",
        role=role,
        is_active=True,
        consent_given=True,
        created_at=datetime.now(timezone.utc),
    )


class TestAdminSettingsAndFeatureFlags(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_get_settings_returns_all_safe_settings(self):
        admin = _make_admin("SUPER_ADMIN")
        now = datetime.now(timezone.utc)
        rows = [
            SystemSetting(id=uuid.uuid4(), key="ENABLE_AI_ASSIST", value="true", value_type="bool", updated_at=now),
            SystemSetting(id=uuid.uuid4(), key="MAINTENANCE_MODE", value="false", value_type="bool", updated_at=now),
            SystemSetting(id=uuid.uuid4(), key="MAX_CONTACTS", value="5", value_type="int", updated_at=now),
            SystemSetting(id=uuid.uuid4(), key="JWT_SECRET", value="do-not-leak", value_type="string", updated_at=now),
        ]

        list_res = MagicMock()
        list_res.scalars.return_value = MagicMock(all=MagicMock(return_value=rows))
        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(return_value=list_res)

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
                res = await client.get(
                    "/api/v1/admin/settings",
                    headers={"Authorization": f"Bearer {tok}"},
                )

        self.assertEqual(res.status_code, 200)
        keys = [item["key"] for item in res.json()["items"]]
        self.assertEqual(keys, ["ENABLE_AI_ASSIST", "MAINTENANCE_MODE", "MAX_CONTACTS"])
        self.assertNotIn("JWT_SECRET", keys)

    async def test_put_setting_updates_correctly_and_logs_audit(self):
        admin = _make_admin("SUPER_ADMIN")
        existing = SystemSetting(
            id=uuid.uuid4(),
            key="MAINTENANCE_MODE",
            value="false",
            value_type="bool",
            description="Maintenance mode",
            updated_at=datetime.now(timezone.utc),
        )
        lookup_res = MagicMock()
        lookup_res.scalar_one_or_none.return_value = existing

        added = []
        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(return_value=lookup_res)
        mock_db.add = MagicMock(side_effect=lambda obj: added.append(obj))
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
                res = await client.put(
                    "/api/v1/admin/settings/MAINTENANCE_MODE",
                    json={"value": True},
                    headers={"Authorization": f"Bearer {tok}"},
                )

        self.assertEqual(res.status_code, 200)
        self.assertEqual(res.json()["value"], "true")
        self.assertEqual(existing.value, "true")
        audits = [o for o in added if isinstance(o, AdminAuditLog)]
        self.assertEqual(len(audits), 1)
        self.assertEqual(audits[0].action, "setting.update")

    async def test_non_super_admin_gets_403(self):
        manager = _make_admin("MANAGER")
        mock_db = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(manager.id, email=manager.email, role="MANAGER")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=manager)):
            async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
                res_get = await client.get(
                    "/api/v1/admin/settings",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                res_put = await client.put(
                    "/api/v1/admin/settings/MAX_CONTACTS",
                    json={"value": 8},
                    headers={"Authorization": f"Bearer {tok}"},
                )

        self.assertEqual(res_get.status_code, 403)
        self.assertEqual(res_put.status_code, 403)

    async def test_feature_flags_helper_returns_correct_boolean_and_int(self):
        ai_row = SystemSetting(
            id=uuid.uuid4(),
            key="ENABLE_AI_ASSIST",
            value="false",
            value_type="bool",
            updated_at=datetime.now(timezone.utc),
        )
        max_row = SystemSetting(
            id=uuid.uuid4(),
            key="MAX_CONTACTS",
            value="10",
            value_type="int",
            updated_at=datetime.now(timezone.utc),
        )

        r1, r2, r3 = MagicMock(), MagicMock(), MagicMock()
        r1.scalar_one_or_none.return_value = ai_row
        r2.scalar_one_or_none.return_value = max_row
        r3.scalar_one_or_none.return_value = None

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[r1, r2, r3])

        self.assertFalse(await is_feature_enabled(mock_db, "ENABLE_AI_ASSIST"))
        self.assertEqual(await get_int_setting(mock_db, "MAX_CONTACTS"), 10)
        # Falls back to default seed value for ENABLE_LOCATION_SHARING ("true")
        self.assertTrue(await is_feature_enabled(mock_db, "ENABLE_LOCATION_SHARING"))
