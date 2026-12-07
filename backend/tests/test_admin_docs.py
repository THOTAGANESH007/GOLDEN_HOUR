"""
Tests for Phase 10 Admin Swagger Auto-Docs (/admin/docs & /admin/openapi.json).
"""
import unittest

from httpx import ASGITransport, AsyncClient

from app.main import app


class TestAdminSwaggerDocs(unittest.IsolatedAsyncioTestCase):
    async def test_admin_swagger_docs_and_openapi_render(self):
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            docs_res = await client.get("/admin/docs")
            self.assertEqual(docs_res.status_code, 200)
            self.assertIn("text/html", docs_res.headers["content-type"])
            self.assertIn("swagger-ui", docs_res.text.lower())
            self.assertIn("/admin/openapi.json", docs_res.text)

            schema_res = await client.get("/admin/openapi.json")
            self.assertEqual(schema_res.status_code, 200)
            paths = schema_res.json().get("paths", {})
            self.assertIn("/api/v1/admin/auth/login", paths)
            self.assertIn("/api/v1/admin/users", paths)
            self.assertIn("/api/v1/admin/audit", paths)
            self.assertIn("/api/v1/admin/settings", paths)
