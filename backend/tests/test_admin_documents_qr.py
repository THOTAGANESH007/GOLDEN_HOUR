"""
Unit & API tests for Admin Panel Phase 4 (Document & QR Management):
- Admin can list all documents across users, inspect download URL, and delete from storage + DB
- QR revoke sets qr_is_active=False and public scan endpoint rejects with 403
- QR regenerate assigns new UID and public scan on old UID returns 404
- Admin QR list + stats endpoints return scan counts and locations
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.models.document import Document
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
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


class TestAdminDocumentsAndQrEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_admin_lists_details_and_deletes_documents_across_users(self):
        admin = _make_admin("SUPER_ADMIN")
        u1 = User(id=uuid.uuid4(), email="p1@goldenhr.in", role="user", is_active=True)
        u1.profile = Profile(id=uuid.uuid4(), user_id=u1.id, full_name="Patient One", qr_uid="QR000001")
        u2 = User(id=uuid.uuid4(), email="p2@goldenhr.in", role="user", is_active=True)
        u2.profile = Profile(id=uuid.uuid4(), user_id=u2.id, full_name="Patient Two", qr_uid="QR000002")

        d1 = Document(
            id=uuid.uuid4(),
            user_id=u1.id,
            file_name="ecg.pdf",
            file_type="lab_report",
            mime_type="application/pdf",
            file_size_bytes=1234,
            storage_path=f"{u1.id}/ecg.pdf",
            public_url="https://cdn.example/ecg.pdf",
            uploaded_at=datetime.now(timezone.utc),
        )
        d1.user = u1
        d2 = Document(
            id=uuid.uuid4(),
            user_id=u2.id,
            file_name="rx.png",
            file_type="prescription",
            mime_type="image/png",
            file_size_bytes=5678,
            storage_path=f"{u2.id}/rx.png",
            public_url=None,
            uploaded_at=datetime.now(timezone.utc),
        )
        d2.user = u2

        count_res = MagicMock()
        count_res.scalar.return_value = 2
        list_res = MagicMock()
        list_res.scalars.return_value = MagicMock(all=MagicMock(return_value=[d1, d2]))

        detail_res = MagicMock()
        detail_res.scalar_one_or_none.return_value = d2

        del_lookup_res = MagicMock()
        del_lookup_res.scalar_one_or_none.return_value = d2

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[count_res, list_res, detail_res, del_lookup_res])
        mock_db.delete = AsyncMock()
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="SUPER_ADMIN")

        mock_storage = MagicMock()
        mock_storage.delete_file = AsyncMock()

        with (
            patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)),
            patch("app.api.v1.admin.documents.get_storage_service", return_value=mock_storage),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                list_resp = await client.get(
                    "/api/v1/admin/documents?page=1&page_size=20",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(list_resp.status_code, 200)
                list_json = list_resp.json()
                self.assertEqual(list_json["total"], 2)
                self.assertEqual(
                    {item["user_email"] for item in list_json["items"]},
                    {"p1@goldenhr.in", "p2@goldenhr.in"},
                )

                det_resp = await client.get(
                    f"/api/v1/admin/documents/{d2.id}",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(det_resp.status_code, 200)
                self.assertIn(d2.storage_path, det_resp.json()["download_url"])

                del_resp = await client.delete(
                    f"/api/v1/admin/documents/{d2.id}",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(del_resp.status_code, 200)
                mock_storage.delete_file.assert_awaited_once_with(d2.storage_path)
                mock_db.delete.assert_awaited_once_with(d2)

    async def test_qr_revoke_invalidates_public_endpoint(self):
        admin = _make_admin("MANAGER")
        owner_id = uuid.uuid4()
        profile = Profile(
            id=uuid.uuid4(),
            user_id=owner_id,
            full_name="Karthik Iyer",
            qr_uid="ABCD1234",
            qr_is_active=True,
        )

        # 1. Admin revoke lookup -> sets qr_is_active=False
        rev_lookup = MagicMock()
        rev_lookup.scalar_one_or_none.return_value = profile

        # 2. Public scan queries: first active lookup returns None, second existence check finds deactivated profile
        pub_active = MagicMock()
        pub_active.scalar_one_or_none.return_value = None
        pub_exists = MagicMock()
        pub_exists.scalar_one_or_none.return_value = profile

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(side_effect=[rev_lookup, pub_active, pub_exists])
        mock_db.add = MagicMock()
        mock_db.commit = AsyncMock()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db
        tok = auth_service.create_access_token(admin.id, email=admin.email, role="MANAGER")

        with patch("app.services.auth_service.get_user_by_id", new=AsyncMock(return_value=admin)):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                rev_resp = await client.post(
                    f"/api/v1/admin/qr/{profile.id}/revoke",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(rev_resp.status_code, 200)
                self.assertFalse(rev_resp.json()["qr_is_active"])
                self.assertFalse(profile.qr_is_active)

                pub_resp = await client.get("/api/v1/qr/public/ABCD1234")
                self.assertEqual(pub_resp.status_code, 403)
                self.assertEqual(pub_resp.json()["detail"], "QR_DEACTIVATED")

    async def test_qr_regenerate_creates_new_uid_and_stats_return_locations(self):
        admin = _make_admin("SUPER_ADMIN")
        owner_id = uuid.uuid4()
        profile = Profile(
            id=uuid.uuid4(),
            user_id=owner_id,
            full_name="Divya Nair",
            qr_uid="OLD11111",
            qr_is_active=False,
        )

        # DB sequence:
        # 1. regenerate lookup
        # 2. _ensure_unique_uid check -> None
        # 3. public scan on old UID active lookup -> None
        # 4. public scan on old UID existence lookup -> None (since UID changed)
        # 5. stats profile lookup -> profile
        # 6. stats events query -> [ev]
        # 7. stats total count -> 1
        r_lookup = MagicMock()
        r_lookup.scalar_one_or_none.return_value = profile

        r_uniq = MagicMock()
        r_uniq.scalar_one_or_none.return_value = None

        r_old_active = MagicMock()
        r_old_active.scalar_one_or_none.return_value = None
        r_old_exists = MagicMock()
        r_old_exists.scalar_one_or_none.return_value = None

        ev = ScanEvent(
            id=uuid.uuid4(),
            user_id=owner_id,
            qr_uid="NEW99999",
            responder_name="Dr. Sen",
            responder_hospital="AIIMS",
            location_area="New Delhi",
            latitude=28.5672,
            longitude=77.2100,
            scanned_at=datetime.now(timezone.utc),
        )
        r_stats_prof = MagicMock()
        r_stats_prof.scalar_one_or_none.return_value = profile
        r_stats_events = MagicMock()
        r_stats_events.scalars.return_value = MagicMock(all=MagicMock(return_value=[ev]))
        r_stats_count = MagicMock()
        r_stats_count.scalar.return_value = 1

        mock_db = AsyncMock()
        mock_db.execute = AsyncMock(
            side_effect=[
                r_lookup,
                r_uniq,
                r_old_active,
                r_old_exists,
                r_stats_prof,
                r_stats_events,
                r_stats_count,
            ]
        )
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
                regen_resp = await client.post(
                    f"/api/v1/admin/qr/{profile.id}/regenerate",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(regen_resp.status_code, 200)
                new_uid = regen_resp.json()["qr_uid"]
                self.assertNotEqual(new_uid, "OLD11111")
                self.assertTrue(regen_resp.json()["qr_is_active"])

                old_pub = await client.get("/api/v1/qr/public/OLD11111")
                self.assertEqual(old_pub.status_code, 404)

                stats_resp = await client.get(
                    f"/api/v1/admin/qr/{profile.id}/stats",
                    headers={"Authorization": f"Bearer {tok}"},
                )
                self.assertEqual(stats_resp.status_code, 200)
                self.assertEqual(stats_resp.json()["scan_count"], 1)
                self.assertEqual(stats_resp.json()["locations"][0]["location_area"], "New Delhi")
