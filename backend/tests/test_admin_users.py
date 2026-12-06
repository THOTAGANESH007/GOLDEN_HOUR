"""
Unit & API tests for Admin Panel Phase 3 (User Management):
- GET    /api/v1/admin/users (paginated results)
- GET    /api/v1/admin/users/stats
- GET    /api/v1/admin/users/{id} (profile + emergency contacts + documents)
- PATCH  /api/v1/admin/users/{id} (updates role & active status)
- DELETE /api/v1/admin/users/{id} (DPDPA soft delete)
- RBAC: only SUPER_ADMIN and MANAGER can access; VIEWER / USER receive 403
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.models.document import Document
from app.models.emergency_contact import EmergencyContact
from app.models.profile import Profile
from app.models.user import User
from app.services import auth_service


def _make_user(
    *,
    role: str = "user",
    email: str | None = "patient@example.com",
    phone: str | None = "+919876543210",
    full_name: str | None = "Rohan Das",
    is_active: bool = True,
) -> User:
    uid = uuid.uuid4()
    u = User(
        id=uid,
        email=email,
        phone=phone,
        role=role,
        is_active=is_active,
        consent_given=True,
        created_at=datetime.now(timezone.utc),
    )
    if full_name:
        u.profile = Profile(
            id=uuid.uuid4(),
            user_id=uid,
            full_name=full_name,
            blood_group="B+",
            qr_uid="GH987654",
            qr_is_active=True,
            allergies=["Sulfa"],
            chronic_conditions=["Asthma"],
            wizard_completed=True,
        )
    else:
        u.profile = None
    u.emergency_contacts = [
        EmergencyContact(
            id=uuid.uuid4(),
            user_id=uid,
            name="Meera Das",
            relation="Mother",
            phone="+919811112222",
            notify_on_scan=True,
        )
    ]
    u.documents = [
        Document(
            id=uuid.uuid4(),
            user_id=uid,
            file_name="cardio_report.pdf",
            file_type="lab_report",
            mime_type="application/pdf",
            file_size_bytes=2048,
            storage_path="docs/cardio_report.pdf",
            uploaded_at=datetime.now(timezone.utc),
        )
    ]
    return u


class TestAdminUsersEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_list_users_returns_paginated_results(self):
        super_admin = _make_user(role="SUPER_ADMIN", email="super@goldenhr.in", full_name="Super Admin")
        user_a = _make_user(role="user", email="a@goldenhr.in", full_name="Alice")
        user_b = _make_user(role="MANAGER", email="b@goldenhr.in", full_name="Bob")

        count_res = MagicMock()
        count_res.scalar.return_value = 5
        list_res = MagicMock()
        list_scalars = MagicMock()
        list_scalars.all.return_value = [user_a, user_b]
        list_res.scalars.return_value = list_scalars

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[count_res, list_res])

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        token = auth_service.create_access_token(
            super_admin.id, email=super_admin.email, role="SUPER_ADMIN"
        )

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=super_admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res = await client.get(
                    "/api/v1/admin/users?page=2&page_size=2",
                    headers={"Authorization": f"Bearer {token}"},
                )

        self.assertEqual(res.status_code, 200)
        data = res.json()
        self.assertEqual(data["total"], 5)
        self.assertEqual(data["page"], 2)
        self.assertEqual(data["page_size"], 2)
        self.assertEqual(len(data["items"]), 2)
        self.assertEqual(data["items"][0]["full_name"], "Alice")
        self.assertEqual(data["items"][1]["role"], "MANAGER")

    async def test_patch_user_updates_role_and_status_correctly(self):
        manager = _make_user(role="MANAGER", email="mgr@goldenhr.in", full_name="Ops Manager")
        target = _make_user(role="user", email="target@goldenhr.in", full_name="Target User")

        target_res = MagicMock()
        target_res.scalar_one_or_none.return_value = target

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(return_value=target_res)
        mock_db.add = MagicMock()
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        token = auth_service.create_access_token(
            manager.id, email=manager.email, role="MANAGER"
        )

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=manager),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res = await client.patch(
                    f"/api/v1/admin/users/{target.id}",
                    json={"role": "VIEWER", "is_active": False},
                    headers={"Authorization": f"Bearer {token}"},
                )

        self.assertEqual(res.status_code, 200)
        body = res.json()
        self.assertEqual(body["role"], "VIEWER")
        self.assertFalse(body["is_active"])
        self.assertEqual(target.role, "VIEWER")
        self.assertFalse(target.is_active)

    async def test_only_super_admin_and_manager_can_access_user_endpoints(self):
        viewer = _make_user(role="VIEWER", email="viewer@goldenhr.in", full_name="Viewer")
        regular = _make_user(role="user", email="reg@goldenhr.in", full_name="Regular")
        mock_db = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        viewer_tok = auth_service.create_access_token(viewer.id, email=viewer.email, role="VIEWER")
        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=viewer),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res_viewer = await client.get(
                    "/api/v1/admin/users",
                    headers={"Authorization": f"Bearer {viewer_tok}"},
                )
        self.assertEqual(res_viewer.status_code, 403)

        reg_tok = auth_service.create_access_token(regular.id, email=regular.email, role="user")
        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=regular),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res_reg = await client.get(
                    "/api/v1/admin/users/stats",
                    headers={"Authorization": f"Bearer {reg_tok}"},
                )
        self.assertEqual(res_reg.status_code, 403)

    async def test_user_detail_stats_and_dpdpa_soft_delete(self):
        super_admin = _make_user(role="SUPER_ADMIN", email="super2@goldenhr.in", full_name="Super")
        target = _make_user(role="user", email="detail@goldenhr.in", full_name="Detail Patient")

        # 1. User detail
        detail_res = MagicMock()
        detail_res.scalar_one_or_none.return_value = target

        # 2. Stats queries (4 counts)
        c1, c2, c3, c4 = MagicMock(), MagicMock(), MagicMock(), MagicMock()
        c1.scalar.return_value = 25
        c2.scalar.return_value = 22
        c3.scalar.return_value = 4
        c4.scalar.return_value = 1

        # 3. Soft-delete lookup
        del_res = MagicMock()
        del_res.scalar_one_or_none.return_value = target

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[detail_res, c1, c2, c3, c4, del_res])
        mock_db.add = MagicMock()
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        token = auth_service.create_access_token(
            super_admin.id, email=super_admin.email, role="SUPER_ADMIN"
        )

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=super_admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                det = await client.get(
                    f"/api/v1/admin/users/{target.id}",
                    headers={"Authorization": f"Bearer {token}"},
                )
                self.assertEqual(det.status_code, 200)
                det_body = det.json()
                self.assertEqual(det_body["profile"]["blood_group"], "B+")
                self.assertEqual(len(det_body["emergency_contacts"]), 1)
                self.assertEqual(det_body["documents"][0]["file_name"], "cardio_report.pdf")

                stats = await client.get(
                    "/api/v1/admin/users/stats",
                    headers={"Authorization": f"Bearer {token}"},
                )
                self.assertEqual(stats.status_code, 200)
                self.assertEqual(stats.json()["total_users"], 25)
                self.assertEqual(stats.json()["active_users"], 22)
                self.assertEqual(stats.json()["new_this_week"], 4)

                soft_del = await client.delete(
                    f"/api/v1/admin/users/{target.id}",
                    headers={"Authorization": f"Bearer {token}"},
                )
                self.assertEqual(soft_del.status_code, 200)
                self.assertEqual(soft_del.json()["status"], "soft_deleted")
                self.assertFalse(target.is_active)
                self.assertIsNotNone(target.deleted_at)
