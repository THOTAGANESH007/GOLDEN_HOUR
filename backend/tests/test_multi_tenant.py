"""
Unit & integration tests for Enterprise Multi-Tenant Mode (Phase 6):
- TenantMiddleware subdomain / header / path resolution
- Automatic SQLAlchemy `do_orm_execute` filtering by `tenant_id`
- Cross-tenant boundary enforcement (tenant A user cannot access tenant B)
- Super-admin-only Tenant CRUD endpoints (`GET`, `POST`, `PATCH /api/v1/admin/tenants`)
- JWT `tenant_id` claim + create tenant -> create user -> verify isolation flow
"""
from datetime import datetime, timezone
import unittest
from unittest.mock import AsyncMock, MagicMock, patch
import uuid

from fastapi import FastAPI, Request
from httpx import ASGITransport, AsyncClient
from sqlalchemy import create_engine, select
from sqlalchemy.dialects import postgresql
from sqlalchemy.orm import Session

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.middleware.tenant_middleware import (
    TenantMiddleware,
    extract_tenant_identifier,
    reset_tenant_context,
    set_tenant_context,
)
from app.models.document import Document
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.tenant import Tenant
from app.models.user import User
from app.services import auth_service


class TestTenantResolutionAndQueryFiltering(unittest.TestCase):
    def test_extract_tenant_identifier_from_subdomain_header_and_path(self):
        # Subdomain extraction
        ident, is_uuid = extract_tenant_identifier(host="apollo.goldenhour.com")
        self.assertEqual(ident, "apollo")
        self.assertFalse(is_uuid)

        # Apex & reserved subdomains ignored
        self.assertEqual(extract_tenant_identifier(host="goldenhour.com"), (None, False))
        self.assertEqual(extract_tenant_identifier(host="www.goldenhour.com"), (None, False))
        self.assertEqual(extract_tenant_identifier(host="localhost:8000"), (None, False))

        # Explicit UUID header takes precedence
        tid = str(uuid.uuid4())
        ident, is_uuid = extract_tenant_identifier(
            host="apollo.goldenhour.com",
            header_tenant_id=tid,
        )
        self.assertEqual(ident, tid)
        self.assertTrue(is_uuid)

        # Path fallback
        ident, is_uuid = extract_tenant_identifier(
            host="localhost:8000",
            path="/tenant/fortis/api/v1/profile/me",
        )
        self.assertEqual(ident, "fortis")
        self.assertFalse(is_uuid)

    def test_sqlalchemy_event_listener_filters_queries_by_tenant_id(self):
        """
        Verify `do_orm_execute` appends `WHERE <table >.tenant_id = ...`
        automatically whenever `current_tenant_id_ctx` is set, and skips when
        `bypass_tenant_filter=True` is passed.
        """
        tenant_a = uuid.uuid4()
        compiled_sqls = []

        engine = create_engine("sqlite:///:memory:")

        def capture_compile_and_abort(conn, cursor, statement, parameters, context, executemany):
            compiled_sqls.append((statement, parameters))

        from sqlalchemy import event

        # Create minimal SQLite tables first before attaching query capture
        Tenant.__table__.create(engine)
        User.__table__.create(engine)
        Document.__table__.create(engine)
        ScanEvent.__table__.create(engine)

        event.listen(engine, "before_cursor_execute", capture_compile_and_abort)

        tokens = set_tenant_context(tenant_a, "tenant-a.goldenhour.com")
        try:
            with Session(engine) as session:
                session.scalars(select(Document)).all()
                session.scalars(select(ScanEvent)).all()
                session.scalars(select(User)).all()
                # Explicit opt-out should omit tenant_id predicate
                session.scalars(
                    select(Document).execution_options(bypass_tenant_filter=True)
                ).all()
        finally:
            reset_tenant_context(tokens)

        self.assertGreaterEqual(len(compiled_sqls), 4)
        self.assertIn("documents.tenant_id =", compiled_sqls[0][0])
        self.assertIn("scan_events.tenant_id =", compiled_sqls[1][0])
        self.assertIn("users.tenant_id =", compiled_sqls[2][0])
        self.assertNotIn("tenant_id =", compiled_sqls[3][0])

        # Verify Profile criteria via PostgreSQL dialect compilation as well
        from app.middleware.tenant_middleware import apply_tenant_criteria

        stmt = apply_tenant_criteria(select(Profile), tenant_a)
        pg_sql = str(stmt.compile(dialect=postgresql.dialect()))
        self.assertIn("profiles.tenant_id =", pg_sql)


class TestTenantIsolationAndEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.tenant_a_id = uuid.uuid4()
        self.tenant_b_id = uuid.uuid4()
        self.super_admin_id = uuid.uuid4()
        self.user_a_id = uuid.uuid4()
        self.user_b_id = uuid.uuid4()

        now = datetime.now(timezone.utc)
        self.tenant_a = Tenant(
            id=self.tenant_a_id,
            name="Apollo Enterprise",
            domain="apollo.goldenhour.com",
            status="active",
            created_at=now,
            updated_at=now,
        )
        self.tenant_b = Tenant(
            id=self.tenant_b_id,
            name="Fortis Health",
            domain="fortis.goldenhour.com",
            status="active",
            created_at=now,
            updated_at=now,
        )
        self.super_admin = User(
            id=self.super_admin_id,
            email="super@goldenhour.com",
            role="SUPER_ADMIN",
            tenant_id=None,
        )
        self.user_a = User(
            id=self.user_a_id,
            email="doc@apollo.org",
            role="user",
            tenant_id=self.tenant_a_id,
        )
        self.user_b = User(
            id=self.user_b_id,
            email="doc@fortis.org",
            role="user",
            tenant_id=self.tenant_b_id,
        )

    async def asyncTearDown(self):
        app.dependency_overrides.clear()

    async def test_middleware_resolves_tenant_from_subdomain(self):
        mini_app = FastAPI()
        mini_app.add_middleware(TenantMiddleware)

        @mini_app.get("/probe")
        async def probe(request: Request):
            return {
                "tenant_id": str(request.state.tenant_id) if request.state.tenant_id else None,
                "tenant_domain": request.state.tenant_domain,
                "requested": request.state.requested_tenant_identifier,
            }

        with patch(
            "app.middleware.tenant_middleware.resolve_tenant_from_identifier",
            new=AsyncMock(return_value=self.tenant_a),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=mini_app), base_url="http://testserver"
            ) as client:
                resp = await client.get(
                    "/probe", headers={"host": "apollo.goldenhour.com"}
                )

        self.assertEqual(resp.status_code, 200)
        body = resp.json()
        self.assertEqual(body["tenant_id"], str(self.tenant_a_id))
        self.assertEqual(body["tenant_domain"], "apollo.goldenhour.com")

    async def test_tenant_crud_endpoints_and_super_admin_guard(self):
        created_tenants: list[Tenant] = [self.tenant_a]
        active_actor = {"user": self.user_a}

        mock_db = AsyncMock()
        mock_db.commit = AsyncMock()
        mock_db.flush = AsyncMock()

        def mock_add(obj):
            if isinstance(obj, Tenant):
                created_tenants.append(obj)

        mock_db.add = MagicMock(side_effect=mock_add)

        async def override_get_db():
            yield mock_db

        async def override_current_user():
            return active_actor["user"]

        app.dependency_overrides[get_db] = override_get_db
        app.dependency_overrides[get_current_user] = override_current_user

        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://testserver"
        ) as client:
            # 1) Non-SUPER_ADMIN cannot access /admin/tenants
            forbidden_resp = await client.get("/api/v1/admin/tenants")
            self.assertEqual(forbidden_resp.status_code, 403)

            # 2) SUPER_ADMIN can list tenants
            active_actor["user"] = self.super_admin
            res_list_tenants = MagicMock()
            res_list_tenants.scalars.return_value.all.return_value = [self.tenant_a]
            res_user_count = MagicMock()
            res_user_count.scalar.return_value = 14
            res_admins = MagicMock()
            res_admins.scalars.return_value.all.return_value = []
            mock_db.execute.side_effect = [res_list_tenants, res_user_count, res_admins]

            list_resp = await client.get("/api/v1/admin/tenants")
            self.assertEqual(list_resp.status_code, 200)
            self.assertEqual(list_resp.json()["total"], 1)
            self.assertEqual(list_resp.json()["items"][0]["name"], "Apollo Enterprise")
            self.assertEqual(list_resp.json()["items"][0]["user_count"], 14)

            # 3) SUPER_ADMIN creates a new tenant
            dup_check = MagicMock()
            dup_check.scalar_one_or_none.return_value = None
            admin_lookup = MagicMock()
            admin_lookup.scalar_one_or_none.return_value = None
            post_count = MagicMock()
            post_count.scalar.return_value = 1
            post_admins = MagicMock()
            post_admins.scalars.return_value.all.return_value = [
                User(
                    id=uuid.uuid4(),
                    email="ops@maxhealth.org",
                    role="admin",
                )
            ]
            mock_db.execute.side_effect = [
                dup_check,
                admin_lookup,
                post_count,
                post_admins,
            ]

            create_resp = await client.post(
                "/api/v1/admin/tenants",
                json={
                    "name": "Max Healthcare",
                    "domain": "max.goldenhour.com",
                    "status": "active",
                    "admin_email": "ops@maxhealth.org",
                },
            )
            self.assertEqual(create_resp.status_code, 201)
            body = create_resp.json()
            self.assertEqual(body["name"], "Max Healthcare")
            self.assertEqual(body["domain"], "max.goldenhour.com")
            self.assertEqual(body["admins"][0]["email"], "ops@maxhealth.org")

            # 4) SUPER_ADMIN patches tenant status to suspended
            lookup_tenant = MagicMock()
            lookup_tenant.scalar_one_or_none.return_value = self.tenant_a
            patch_count = MagicMock()
            patch_count.scalar.return_value = 14
            patch_admins = MagicMock()
            patch_admins.scalars.return_value.all.return_value = []
            mock_db.execute.side_effect = [lookup_tenant, patch_count, patch_admins]

            patch_resp = await client.patch(
                f"/api/v1/admin/tenants/{self.tenant_a_id}",
                json={"status": "suspended"},
            )
            self.assertEqual(patch_resp.status_code, 200)
            self.assertEqual(patch_resp.json()["status"], "suspended")

    async def test_integration_create_tenant_user_jwt_and_cross_tenant_isolation(self):
        """
        End-to-end isolation test:
        - Issue JWT for user_a with tenant_a claim
        - User A attempting to access a resource under Tenant B header is denied (403)
        - SQLite session confirms Tenant A query returns Tenant A docs only (never Tenant B)
        """
        token_a = auth_service.create_access_token(
            self.user_a_id, tenant_id=self.tenant_a_id
        )
        decoded = auth_service.decode_token(token_a)
        self.assertEqual(decoded["tenant_id"], str(self.tenant_a_id))

        # Mock DB returning user_a during get_current_user, but request specifies Tenant B header
        mock_db = AsyncMock()
        app.dependency_overrides[get_db] = lambda: mock_db

        with (
            patch(
                "app.middleware.tenant_middleware.resolve_tenant_from_identifier",
                new=AsyncMock(return_value=self.tenant_b),
            ),
            patch(
                "app.services.auth_service.get_user_by_id",
                new=AsyncMock(return_value=self.user_a),
            ),
        ):
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                cross_resp = await client.get(
                    "/api/v1/documents",
                    headers={
                        "Authorization": f"Bearer {token_a}",
                        "X-Tenant-ID": str(self.tenant_b_id),
                    },
                )
        self.assertEqual(cross_resp.status_code, 403)
        self.assertIn("Cross-tenant", cross_resp.json()["detail"])

        # Data-layer isolation check using real SQLite tables
        engine = create_engine("sqlite:///:memory:")
        Tenant.__table__.create(engine)
        User.__table__.create(engine)
        Document.__table__.create(engine)

        with Session(engine) as session:
            session.add_all([self.tenant_a, self.tenant_b, self.user_a, self.user_b])
            session.add_all(
                [
                    Document(
                        id=uuid.uuid4(),
                        tenant_id=self.tenant_a_id,
                        user_id=self.user_a_id,
                        file_name="apollo_ecg.pdf",
                        file_type="lab_report",
                        mime_type="application/pdf",
                        file_size_bytes=1200,
                        storage_path="/apollo/ecg.pdf",
                    ),
                    Document(
                        id=uuid.uuid4(),
                        tenant_id=self.tenant_b_id,
                        user_id=self.user_b_id,
                        file_name="fortis_rx.pdf",
                        file_type="prescription",
                        mime_type="application/pdf",
                        file_size_bytes=900,
                        storage_path="/fortis/rx.pdf",
                    ),
                ]
            )
            session.commit()

            tokens = set_tenant_context(self.tenant_a_id, "apollo.goldenhour.com")
            try:
                visible_docs = session.scalars(select(Document)).all()
            finally:
                reset_tenant_context(tokens)

            self.assertEqual(len(visible_docs), 1)
            self.assertEqual(visible_docs[0].file_name, "apollo_ecg.pdf")


if __name__ == "__main__":
    unittest.main()
