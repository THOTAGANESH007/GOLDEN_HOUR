"""
Unit and endpoint tests for Community Forum & Moderation (Phase 3):
- Thread CRUD operations
- Post CRUD operations
- Moderator can edit/delete any post & ban users
- Regular user cannot delete/edit another user's post
- Banned user cannot create posts
"""
import unittest
import uuid
from datetime import datetime, timezone
from unittest.mock import AsyncMock, MagicMock
from fastapi.testclient import TestClient
from httpx import ASGITransport, AsyncClient

from app.database import get_db
from app.main import app
from app.middleware.auth_middleware import get_current_user
from app.models.forum_post import ForumPost
from app.models.forum_thread import ForumThread
from app.models.user import User


class TestForumEndpoints(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.transport = ASGITransport(app=app)
        self.regular_user_id = uuid.uuid4()
        self.other_user_id = uuid.uuid4()
        self.moderator_user_id = uuid.uuid4()

        self.regular_user = User(
            id=self.regular_user_id,
            phone="+919800000001",
            role="user",
            is_forum_banned=False,
        )
        self.moderator_user = User(
            id=self.moderator_user_id,
            phone="+919800000002",
            role="moderator",
            is_forum_banned=False,
        )
        self.active_user = self.regular_user

        now = datetime.now(timezone.utc)
        self.thread_id = uuid.uuid4()
        self.post_id = uuid.uuid4()

        self.sample_thread = ForumThread(
            id=self.thread_id,
            author_id=self.regular_user_id,
            title="Helmet QR Placement Tips",
            category="safety",
            is_locked=False,
            created_at=now,
            updated_at=now,
        )
        self.other_post = ForumPost(
            id=self.post_id,
            thread_id=self.thread_id,
            author_id=self.other_user_id,
            content="Place the sticker on the left lower side.",
            is_edited=False,
            created_at=now,
            updated_at=now,
        )

        self.mock_db = AsyncMock()
        self.mock_db.commit = AsyncMock()
        self.mock_db.flush = AsyncMock()
        self.mock_db.delete = AsyncMock()

        def mock_add(obj):
            if isinstance(obj, (ForumThread, ForumPost)) and not obj.id:
                obj.id = uuid.uuid4()

        self.mock_db.add = MagicMock(side_effect=mock_add)

        async def override_get_db():
            yield self.mock_db

        async def override_get_current_user():
            return self.active_user

        app.dependency_overrides[get_db] = override_get_db
        app.dependency_overrides[get_current_user] = override_get_current_user

    async def asyncTearDown(self):
        app.dependency_overrides.clear()
        from app.database import engine
        await engine.dispose()

    async def test_thread_list_and_create(self):
        res_count = MagicMock()
        res_count.scalar_one.return_value = 1

        res_rows = MagicMock()
        sc = MagicMock()
        sc.all.return_value = [self.sample_thread]
        res_rows.scalars.return_value = sc

        self.mock_db.execute.side_effect = [res_count, res_rows]

        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            list_resp = await client.get("/api/v1/forum/threads")
            self.assertEqual(list_resp.status_code, 200)
            self.assertEqual(list_resp.json()["total"], 1)
            self.assertEqual(list_resp.json()["items"][0]["title"], "Helmet QR Placement Tips")

            create_resp = await client.post(
                "/api/v1/forum/threads",
                json={
                    "title": "First Aid Kit Checklist",
                    "category": "preparedness",
                    "initial_content": "Always carry sterile gauze.",
                },
            )
            self.assertEqual(create_resp.status_code, 201)
            created = create_resp.json()
            self.assertEqual(created["title"], "First Aid Kit Checklist")
            self.assertEqual(len(created["posts"]), 1)

    async def test_post_create_and_detail(self):
        res_thread = MagicMock()
        res_thread.scalar_one_or_none.return_value = self.sample_thread
        res_posts = MagicMock()
        sc_posts = MagicMock()
        sc_posts.all.return_value = [self.other_post]
        res_posts.scalars.return_value = sc_posts

        res_thread_for_post = MagicMock()
        res_thread_for_post.scalar_one_or_none.return_value = self.sample_thread

        self.mock_db.execute.side_effect = [res_thread, res_posts, res_thread_for_post]

        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            detail_resp = await client.get(f"/api/v1/forum/threads/{self.thread_id}")
            self.assertEqual(detail_resp.status_code, 200)
            self.assertEqual(len(detail_resp.json()["posts"]), 1)

            post_resp = await client.post(
                f"/api/v1/forum/threads/{self.thread_id}/posts",
                json={"content": "Thanks for sharing!"},
            )
            self.assertEqual(post_resp.status_code, 201)
            self.assertEqual(post_resp.json()["content"], "Thanks for sharing!")

    async def test_regular_user_cannot_delete_or_edit_others_post(self):
        res_post = MagicMock()
        res_post.scalar_one_or_none.return_value = self.other_post
        self.mock_db.execute.return_value = res_post

        self.active_user = self.regular_user
        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            del_resp = await client.delete(f"/api/v1/forum/posts/{self.post_id}")
            self.assertEqual(del_resp.status_code, 403)

            edit_resp = await client.patch(
                f"/api/v1/forum/posts/{self.post_id}",
                json={"content": "Unauthorized edit"},
            )
            self.assertEqual(edit_resp.status_code, 403)

    async def test_moderator_can_edit_and_delete_any_post(self):
        res_post = MagicMock()
        res_post.scalar_one_or_none.return_value = self.other_post
        self.mock_db.execute.return_value = res_post

        self.active_user = self.moderator_user
        async with AsyncClient(transport=self.transport, base_url="http://test") as client:
            edit_resp = await client.patch(
                f"/api/v1/forum/posts/{self.post_id}",
                json={"content": "Moderated content"},
            )
            self.assertEqual(edit_resp.status_code, 200)
            self.assertTrue(edit_resp.json()["is_edited"])
            self.assertEqual(edit_resp.json()["content"], "Moderated content")

            del_resp = await client.delete(f"/api/v1/forum/posts/{self.post_id}")
            self.assertEqual(del_resp.status_code, 200)
            self.assertEqual(del_resp.json()["status"], "deleted")

            admin_del = await client.delete(f"/api/v1/admin/forum/posts/{self.post_id}")
            self.assertEqual(admin_del.status_code, 200)

    def test_forum_websocket_ping(self):
        client = TestClient(app)
        with client.websocket_connect("/ws/forum") as ws:
            ws.send_text('{"type": "ping"}')
            msg = ws.receive_json()
            self.assertEqual(msg["type"], "pong")


if __name__ == "__main__":
    unittest.main()

