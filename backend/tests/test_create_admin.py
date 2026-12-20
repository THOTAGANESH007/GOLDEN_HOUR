"""Tests for scripts/create_admin.py."""
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from app.models.user import User
from app.services import auth_service
from scripts.create_admin import check_password, upsert_admin


def _db():
    db = AsyncMock()
    db.add = MagicMock()
    db.commit = AsyncMock()
    return db


class TestCheckPassword(unittest.TestCase):
    def test_rejects_weak_passwords(self):
        self.assertIsNotNone(check_password("Short1A"))
        self.assertIsNotNone(check_password("alllowercase123"))
        self.assertIsNotNone(check_password("ALLUPPERCASE123"))
        self.assertIsNotNone(check_password("NoDigitsAtAllHere"))
        self.assertIsNotNone(check_password("Aa1" + "x" * 80))

    def test_accepts_strong_password(self):
        self.assertIsNone(check_password("Golden-Hour-2026"))


class TestUpsertAdmin(unittest.IsolatedAsyncioTestCase):
    async def test_creates_new_super_admin(self):
        db = _db()
        with patch.object(auth_service, "get_user_by_email", AsyncMock(return_value=None)):
            user, created = await upsert_admin(db, "  Admin@Example.com ", "Golden-Hour-2026")

        self.assertTrue(created)
        db.add.assert_called_once_with(user)
        db.commit.assert_awaited_once()
        self.assertEqual(user.email, "admin@example.com")
        self.assertEqual(user.role, "SUPER_ADMIN")
        self.assertTrue(user.is_active)
        self.assertTrue(auth_service.verify_password("Golden-Hour-2026", user.password_hash))

    async def test_promotes_existing_user_and_revokes_sessions(self):
        existing = User(
            id=uuid.uuid4(),
            email="member@example.com",
            role="user",
            is_active=False,
            refresh_token_hash="old",
        )
        db = _db()
        with patch.object(auth_service, "get_user_by_email", AsyncMock(return_value=existing)):
            user, created = await upsert_admin(db, "member@example.com", "Golden-Hour-2026", "viewer")

        self.assertFalse(created)
        self.assertIs(user, existing)
        db.add.assert_not_called()
        self.assertEqual(user.role, "VIEWER")
        self.assertTrue(user.is_active)
        self.assertIsNone(user.refresh_token_hash)

    async def test_rejects_unknown_role(self):
        with self.assertRaises(ValueError):
            await upsert_admin(_db(), "a@example.com", "Golden-Hour-2026", "owner")


if __name__ == "__main__":
    unittest.main()
