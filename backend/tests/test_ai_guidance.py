"""
Unit and endpoint tests for AI-Powered Emergency Guidance (Phase 2):
- Input validation (non-empty situation text)
- Gemini service structured JSON parsing (mock API)
- Rate limiter enforcement (10 req/hour per user)
- Audit log persistence in ai_guidance_log
"""
import json
import unittest
import uuid
from datetime import datetime, timezone
from unittest.mock import AsyncMock, MagicMock, patch
from httpx import ASGITransport, AsyncClient

from app.api.v1.ai import reset_ai_rate_limiter
from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.ai_guidance_log import AiGuidanceLog
from app.models.user import User
from app.services import gemini_service


class TestAiGuidanceService(unittest.IsolatedAsyncioTestCase):
    async def test_gemini_service_returns_structured_suggestions(self):
        mock_api_response = MagicMock()
        mock_api_response.status_code = 200
        mock_api_response.json.return_value = {
            "candidates": [
                {
                    "content": {
                        "parts": [
                            {
                                "text": json.dumps(
                                    {
                                        "summary": "Apply direct pressure immediately.",
                                        "steps": [
                                            "Press clean cloth firmly onto wound.",
                                            "Keep limb still and elevated if safe.",
                                            "Dial 108/112 if bleeding persists.",
                                        ],
                                        "warning_signs": [
                                            "Dizziness",
                                            "Rapid pulse",
                                        ],
                                        "call_emergency_immediately": True,
                                    }
                                )
                            }
                        ]
                    }
                }
            ]
        }

        mock_client = AsyncMock()
        mock_client.__aenter__.return_value = mock_client
        mock_client.post.return_value = mock_api_response

        with (
            patch.object(gemini_service.settings, "gemini_api_key", "test-gemini-key"),
            patch("app.services.gemini_service.httpx.AsyncClient", return_value=mock_client),
        ):
            result = await gemini_service.generate_emergency_guidance(
                "Deep forearm cut with heavy bleeding"
            )

        self.assertEqual(result.source, "gemini")
        self.assertFalse(result.is_fallback)
        self.assertEqual(result.summary, "Apply direct pressure immediately.")
        self.assertEqual(len(result.steps), 3)
        self.assertEqual(result.warning_signs, ["Dizziness", "Rapid pulse"])
        self.assertTrue(result.call_emergency_immediately)

    async def test_gemini_service_fallback_when_unconfigured(self):
        with patch.object(gemini_service.settings, "gemini_api_key", ""):
            result = await gemini_service.generate_emergency_guidance(
                "Kitchen oil burn on hand"
            )

        self.assertEqual(result.source, "offline_fallback")
        self.assertTrue(result.is_fallback)
        self.assertGreaterEqual(len(result.steps), 3)


class TestAiGuidanceEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        reset_ai_rate_limiter()
        self.transport = ASGITransport(app=app)
        self.user_id = uuid.uuid4()
        self.mock_user = User(id=self.user_id, phone="+919876543210")

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()

        def mock_add(obj):
            if isinstance(obj, AiGuidanceLog):
                if not obj.id:
                    obj.id = uuid.uuid4()
                if not obj.created_at:
                    obj.created_at = datetime.now(timezone.utc)

        self.mock_db.add = MagicMock(side_effect=mock_add)
        self.mock_db.refresh = AsyncMock()

        async def override_get_db():
            yield self.mock_db

        async def override_get_current_user():
            return self.mock_user

        app.dependency_overrides[get_db] = override_get_db
        app.dependency_overrides[get_current_user] = override_get_current_user

    async def asyncTearDown(self):
        reset_ai_rate_limiter()
        app.dependency_overrides.clear()
        from app.database import engine
        await engine.dispose()

    async def test_guidance_validates_non_empty_situation(self):
        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            resp_empty = await client.post(
                "/api/v1/ai/guidance",
                json={"situation": "   "},
            )
            self.assertEqual(resp_empty.status_code, 422)

    async def test_guidance_logs_request_in_db(self):
        with patch.object(gemini_service.settings, "gemini_api_key", ""):
            async with AsyncClient(transport=self.transport, base_url="http://test") as client:
                response = await client.post(
                    "/api/v1/ai/guidance",
                    json={"situation": "Person choking at dinner table"},
                )

        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertIn("log_id", data)
        self.assertIn("EMERGENCY SAFETY DISCLAIMER", data["disclaimer"])
        self.assertEqual(data["remaining_requests_this_hour"], 9)
        self.mock_db.add.assert_called_once()
        logged_obj = self.mock_db.add.call_args[0][0]
        self.assertIsInstance(logged_obj, AiGuidanceLog)
        self.assertEqual(logged_obj.situation, "Person choking at dinner table")
        self.mock_db.commit.assert_awaited_once()

    async def test_rate_limiter_blocks_excess_requests(self):
        with patch.object(gemini_service.settings, "gemini_api_key", ""):
            async with AsyncClient(transport=self.transport, base_url="http://test") as client:
                for i in range(10):
                    resp = await client.post(
                        "/api/v1/ai/guidance",
                        json={"situation": f"Emergency test situation {i}"},
                    )
                    self.assertEqual(resp.status_code, 200)

                blocked = await client.post(
                    "/api/v1/ai/guidance",
                    json={"situation": "Eleventh emergency request"},
                )
                self.assertEqual(blocked.status_code, 429)


if __name__ == "__main__":
    unittest.main()

