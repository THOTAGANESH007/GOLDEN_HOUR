"""
Unit tests for Profile Photo Upload, Validation, Thumbnailing & Removal (Phase 16):
- POST   /api/v1/profile/photo stores photo + 128x128 thumbnail and updates photo_url
- Rejects > 2 MB files and unsupported MIME types (400)
- DELETE /api/v1/profile/photo removes file from storage and clears photo_url
"""
from datetime import datetime, timezone
import io
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from httpx import ASGITransport, AsyncClient
from PIL import Image

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.profile import Profile
from app.models.user import User


def _make_png_bytes(width: int = 256, height: int = 256) -> bytes:
    buf = io.BytesIO()
    img = Image.new("RGBA", (width, height), color=(180, 30, 30, 255))
    img.save(buf, format="PNG")
    return buf.getvalue()


class _FakeResult:
    def __init__(self, scalar_val=None):
        self._scalar = scalar_val

    def scalar_one_or_none(self):
        return self._scalar


class TestProfilePhotoEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.user_id = uuid.uuid4()
        self.user = User(id=self.user_id, phone="+919876543210", role="user")
        now = datetime.now(timezone.utc)
        self.profile = Profile(
            id=uuid.uuid4(),
            user_id=self.user_id,
            qr_uid="PHO12345",
            qr_is_active=True,
            full_name="Priya Nair",
            show_name=True,
            show_dob=True,
            show_photo=True,
            show_insurance=True,
            is_organ_donor=False,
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

    async def test_photo_upload_stores_file_thumbnail_and_updates_photo_url(self):
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(self.profile))
        saved_calls = []

        async def fake_save_file(*, user_id, filename, contents, mime_type):
            saved_calls.append((filename, len(contents), contents))
            path = f"{user_id}/abc_{filename}"
            return path, f"https://cdn.example.com/api/v1/documents/raw/{path}"

        with patch("app.api.v1.profile.StorageService") as mock_storage_cls:
            storage_inst = mock_storage_cls.return_value
            storage_inst.save_file = AsyncMock(side_effect=fake_save_file)

            png_bytes = _make_png_bytes(512, 512)
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                resp = await client.post(
                    "/api/v1/profile/photo",
                    files={"file": ("avatar.png", png_bytes, "image/png")},
                )

        self.assertEqual(resp.status_code, 200)
        data = resp.json()
        self.assertIn("/raw/", data["photo_url"])
        self.assertIn("thumb_avatar.png", data["thumbnail_url"])
        self.assertEqual(len(saved_calls), 2)

        # Verify stored thumbnail image dimensions are 128x128
        thumb_bytes = saved_calls[1][2]
        with Image.open(io.BytesIO(thumb_bytes)) as thumb_img:
            self.assertEqual(thumb_img.size, (128, 128))

    async def test_photo_validation_rejects_oversize_and_bad_mime(self):
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            bad_mime = await client.post(
                "/api/v1/profile/photo",
                files={"file": ("doc.pdf", b"%PDF-1.4", "application/pdf")},
            )
            self.assertEqual(bad_mime.status_code, 400)

            too_large = b"\x00" * (2 * 1024 * 1024 + 10)
            bad_size = await client.post(
                "/api/v1/profile/photo",
                files={"file": ("huge.jpg", too_large, "image/jpeg")},
            )
            self.assertEqual(bad_size.status_code, 400)
            self.assertIn("2 MB", bad_size.json()["detail"])

    async def test_delete_photo_removes_file_from_storage(self):
        self.profile.photo_url = (
            f"https://cdn.example.com/api/v1/documents/raw/{self.user_id}/abc_avatar.png"
        )
        self.mock_db.execute = AsyncMock(return_value=_FakeResult(self.profile))

        with patch("app.api.v1.profile.StorageService") as mock_storage_cls:
            storage_inst = mock_storage_cls.return_value
            storage_inst.delete_file = AsyncMock()

            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                del_resp = await client.delete("/api/v1/profile/photo")

        self.assertEqual(del_resp.status_code, 200)
        self.assertIsNone(del_resp.json()["photo_url"])
        storage_inst.delete_file.assert_awaited()
