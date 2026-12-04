"""
Observability tests for Phase 8:
- Structured JSON logging output format
- Custom Sentry tags set for admin actions and `/api/v1/admin/*` endpoints
"""
import io
import json
import logging
import unittest
from unittest.mock import patch

from httpx import ASGITransport, AsyncClient

from app.core.observability import (
    StructuredJsonFormatter,
    tag_admin_action,
)
from app.main import app


class TestObservability(unittest.IsolatedAsyncioTestCase):
    def test_structured_json_formatter_emits_valid_json_with_fields(self):
        stream = io.StringIO()
        handler = logging.StreamHandler(stream)
        handler.setFormatter(StructuredJsonFormatter())

        logger = logging.getLogger("test.json.logger")
        logger.handlers = [handler]
        logger.setLevel(logging.INFO)
        logger.propagate = False

        logger.info(
            "Tenant updated",
            extra={
                "admin_action": "patch_tenants",
                "admin_area": "tenants",
                "status_code": 200,
            },
        )

        raw = stream.getvalue().strip()
        parsed = json.loads(raw)
        self.assertEqual(parsed["level"], "INFO")
        self.assertEqual(parsed["message"], "Tenant updated")
        self.assertEqual(parsed["admin_action"], "patch_tenants")
        self.assertEqual(parsed["admin_area"], "tenants")
        self.assertEqual(parsed["status_code"], 200)
        self.assertIn("timestamp", parsed)

    def test_tag_admin_action_sets_sentry_tags(self):
        with patch("app.core.observability.sentry_sdk.set_tag") as mock_set_tag:
            tag_admin_action(
                "create_tenant",
                area="tenants",
                actor_id="user-1",
                actor_role="SUPER_ADMIN",
                tenant_id="tenant-42",
            )

        mock_set_tag.assert_any_call("admin.action", "create_tenant")
        mock_set_tag.assert_any_call("admin.area", "tenants")
        mock_set_tag.assert_any_call("admin.actor_role", "SUPER_ADMIN")
        mock_set_tag.assert_any_call("admin.actor_id", "user-1")
        mock_set_tag.assert_any_call("tenant.id", "tenant-42")

    async def test_admin_middleware_tags_sentry_on_admin_requests(self):
        with patch("app.core.observability.sentry_sdk.set_tag") as mock_set_tag:
            async with AsyncClient(
                transport=ASGITransport(app=app), base_url="http://testserver"
            ) as client:
                await client.get("/api/v1/admin/reports/sos")

        mock_set_tag.assert_any_call("admin.area", "reports")
        mock_set_tag.assert_any_call("admin.method", "GET")
        mock_set_tag.assert_any_call("admin.endpoint", "/api/v1/admin/reports/sos")

