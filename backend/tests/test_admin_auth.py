"""
Unit & API tests for Admin Panel Phase 2 (Authentication & RBAC):
- POST /api/v1/admin/auth/login (valid credentials -> JWT with claims, invalid -> 401)
- POST /api/v1/admin/auth/refresh (token rotation & reuse rejection)
- POST /api/v1/admin/auth/logout (server-side revocation)
- require_admin_role('SUPER_ADMIN') blocks VIEWER role (403)
- Expired JWT token rejected with 401
"""
from datetime import datetime, timedelta, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from fastapi import Depends
from httpx import ASGITransport, AsyncClient
from jose import jwt

from app.config import get_settings
from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import require_admin_role
from app.models.admin_role import AdminRole
from app.models.user import User
from app.services import auth_service


def _make_admin_user(
    *,
    email: str = "super@goldenhr.in",
    role: str = "SUPER_ADMIN",
    password: str = "StrongPass!2026",
) -> User:
    return User(
        id=uuid.uuid4(),
        email=email,
        role=role,
        password_hash=auth_service.hash_password(password),
        consent_given=True,
    )


def _mock_db_with_permissions(permissions: list[str] | None = None):
    mock_db = AsyncMock()
    role_obj = None
    if permissions is not None:
        role_obj = AdminRole(id=uuid.uuid4(), name="SUPER_ADMIN", permissions=permissions)
    scalar_result = MagicMock()
    scalar_result.scalar_one_or_none.return_value = role_obj
    mock_db.execute = AsyncMock(return_value=scalar_result)
    mock_db.add = MagicMock()
    mock_db.commit = AsyncMock()
    return mock_db


class TestAdminAuthAndRBAC(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_admin_login_valid_credentials_returns_jwt_with_claims(self):
        admin = _make_admin_user(
            email="admin@goldenhr.in", role="SUPER_ADMIN", password="AdminPass!1"
        )
        mock_db = _mock_db_with_permissions(["users:read", "roles:manage"])

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        with patch(
            "app.services.auth_service.get_user_by_email",
            new=AsyncMock(return_value=admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res = await client.post(
                    "/api/v1/admin/auth/login",
                    json={"email": "admin@goldenhr.in", "password": "AdminPass!1"},
                )

        self.assertEqual(res.status_code, 200)
        body = res.json()
        self.assertEqual(body["token_type"], "bearer")
        self.assertEqual(body["user"]["email"], "admin@goldenhr.in")
        self.assertEqual(body["user"]["role"], "SUPER_ADMIN")
        self.assertIn("roles:manage", body["user"]["permissions"])

        decoded = auth_service.decode_token(body["access_token"])
        self.assertEqual(decoded["user_id"], str(admin.id))
        self.assertEqual(decoded["sub"], str(admin.id))
        self.assertEqual(decoded["email"], "admin@goldenhr.in")
        self.assertEqual(decoded["role"], "SUPER_ADMIN")
        self.assertIn("exp", decoded)
        self.assertEqual(
            admin.refresh_token_hash, auth_service.hash_token(body["refresh_token"])
        )

    async def test_admin_login_invalid_credentials_returns_401(self):
        admin = _make_admin_user(
            email="manager@goldenhr.in", role="MANAGER", password="CorrectPassword"
        )
        mock_db = _mock_db_with_permissions()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        with patch(
            "app.services.auth_service.get_user_by_email",
            new=AsyncMock(return_value=admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res_bad_pw = await client.post(
                    "/api/v1/admin/auth/login",
                    json={"email": "manager@goldenhr.in", "password": "WrongPassword"},
                )
        self.assertEqual(res_bad_pw.status_code, 401)

        with patch(
            "app.services.auth_service.get_user_by_email",
            new=AsyncMock(return_value=None),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                res_missing = await client.post(
                    "/api/v1/admin/auth/login",
                    json={"email": "nobody@goldenhr.in", "password": "AnyPassword"},
                )
        self.assertEqual(res_missing.status_code, 401)

    async def test_require_admin_role_super_admin_blocks_viewer_and_allows_super_admin(self):
        viewer = _make_admin_user(email="viewer@goldenhr.in", role="VIEWER")
        super_admin = _make_admin_user(email="super@goldenhr.in", role="SUPER_ADMIN")
        mock_db = _mock_db_with_permissions()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        route_path = "/api/v1/admin/_test_super_only"
        if not any(getattr(r, "path", None) == route_path for r in app.routes):

            @app.get(route_path)
            async def _super_only(
                current_user: User = Depends(require_admin_role("SUPER_ADMIN")),
            ):
                return {"ok": True, "role": current_user.role}

        viewer_token = auth_service.create_access_token(
            viewer.id, email=viewer.email, role="VIEWER"
        )
        super_token = auth_service.create_access_token(
            super_admin.id, email=super_admin.email, role="SUPER_ADMIN"
        )

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=viewer),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                blocked = await client.get(
                    route_path, headers={"Authorization": f"Bearer {viewer_token}"}
                )
        self.assertEqual(blocked.status_code, 403)

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=super_admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                allowed = await client.get(
                    route_path, headers={"Authorization": f"Bearer {super_token}"}
                )
        self.assertEqual(allowed.status_code, 200)
        self.assertEqual(allowed.json(), {"ok": True, "role": "SUPER_ADMIN"})

    async def test_expired_token_returns_401(self):
        settings = get_settings()
        expired_payload = {
            "sub": str(uuid.uuid4()),
            "user_id": str(uuid.uuid4()),
            "email": "admin@goldenhr.in",
            "role": "SUPER_ADMIN",
            "type": "access",
            "exp": datetime.now(timezone.utc) - timedelta(minutes=5),
        }
        expired_token = jwt.encode(
            expired_payload, settings.secret_key, algorithm=settings.algorithm
        )

        mock_db = _mock_db_with_permissions()

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            res = await client.get(
                "/api/v1/admin/auth/me",
                headers={"Authorization": f"Bearer {expired_token}"},
            )
        self.assertEqual(res.status_code, 401)

    async def test_refresh_token_rotation_and_logout_revocation(self):
        admin = _make_admin_user(email="manager2@goldenhr.in", role="MANAGER")
        initial_refresh = auth_service.create_refresh_token(admin.id)
        admin.refresh_token_hash = auth_service.hash_token(initial_refresh)
        mock_db = _mock_db_with_permissions(["users:read"])

        async def override_db():
            yield mock_db

        app.dependency_overrides[get_db] = override_db

        with patch(
            "app.services.auth_service.get_user_by_id",
            new=AsyncMock(return_value=admin),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://test"
            ) as client:
                refresh_res = await client.post(
                    "/api/v1/admin/auth/refresh",
                    json={"refresh_token": initial_refresh},
                )
                self.assertEqual(refresh_res.status_code, 200)
                rotated = refresh_res.json()
                self.assertNotEqual(rotated["refresh_token"], initial_refresh)

                reuse_res = await client.post(
                    "/api/v1/admin/auth/refresh",
                    json={"refresh_token": initial_refresh},
                )
                self.assertEqual(reuse_res.status_code, 401)

                logout_res = await client.post(
                    "/api/v1/admin/auth/logout",
                    headers={"Authorization": f"Bearer {rotated['access_token']}"},
                )
                self.assertEqual(logout_res.status_code, 200)
                self.assertIsNone(admin.refresh_token_hash)
