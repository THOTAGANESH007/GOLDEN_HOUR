"""
Community Forum endpoints & WebSocket handler (Phase 3):
- GET  /api/v1/forum/threads
- POST /api/v1/forum/threads
- GET  /api/v1/forum/threads/{id}
- POST /api/v1/forum/threads/{id}/posts
- PATCH /api/v1/forum/posts/{id}
- DELETE /api/v1/forum/posts/{id}
- WS /ws/forum
"""
from datetime import datetime, timezone
import json
import logging
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, WebSocket, WebSocketDisconnect, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.forum_post import ForumPost
from app.models.forum_thread import ForumThread
from app.models.user import User
from app.schemas.forum import (
    ForumPostCreate,
    ForumPostResponse,
    ForumPostUpdate,
    ForumThreadCreate,
    ForumThreadDetailResponse,
    ForumThreadListResponse,
    ForumThreadResponse,
)

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/forum", tags=["Community Forum"])

MODERATOR_ROLES = {"moderator", "admin"}


def _is_moderator(user: User) -> bool:
    return getattr(user, "role", "user") in MODERATOR_ROLES


class ForumConnectionManager:
    """Manages active /ws/forum WebSocket clients for live forum updates."""

    def __init__(self) -> None:
        self._connections: set[WebSocket] = set()

    async def connect(self, websocket: WebSocket) -> None:
        await websocket.accept()
        self._connections.add(websocket)

    def disconnect(self, websocket: WebSocket) -> None:
        self._connections.discard(websocket)

    async def broadcast(self, event: dict) -> None:
        if not self._connections:
            return
        payload = json.dumps(event, default=str)
        dead: list[WebSocket] = []
        for ws in list(self._connections):
            try:
                await ws.send_text(payload)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self._connections.discard(ws)


forum_ws_manager = ForumConnectionManager()


async def handle_forum_websocket(websocket: WebSocket) -> None:
    """WebSocket endpoint `/ws/forum` for real-time thread & post broadcasts."""
    await forum_ws_manager.connect(websocket)
    try:
        while True:
            text = await websocket.receive_text()
            try:
                msg = json.loads(text)
            except Exception:
                await websocket.send_text(
                    json.dumps({"type": "error", "message": "Invalid JSON payload"})
                )
                continue

            if msg.get("type") == "ping":
                await websocket.send_text(json.dumps({"type": "pong"}))
            elif msg.get("type") == "subscribe":
                await websocket.send_text(
                    json.dumps(
                        {
                            "type": "subscribed",
                            "thread_id": msg.get("thread_id"),
                        }
                    )
                )
    except WebSocketDisconnect:
        forum_ws_manager.disconnect(websocket)
    except Exception:
        forum_ws_manager.disconnect(websocket)


def _to_thread_response(thread: ForumThread, post_count: int = 0) -> ForumThreadResponse:
    now = datetime.now(timezone.utc)
    return ForumThreadResponse(
        id=thread.id,
        author_id=thread.author_id,
        title=thread.title,
        category=thread.category,
        is_locked=bool(thread.is_locked),
        post_count=post_count,
        created_at=thread.created_at or now,
        updated_at=thread.updated_at or now,
    )


def _to_post_response(post: ForumPost) -> ForumPostResponse:
    now = datetime.now(timezone.utc)
    return ForumPostResponse(
        id=post.id,
        thread_id=post.thread_id,
        author_id=post.author_id,
        content=post.content,
        is_edited=bool(post.is_edited),
        created_at=post.created_at or now,
        updated_at=post.updated_at or now,
    )


@router.get("/threads", response_model=ForumThreadListResponse)
async def list_threads(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    search: str | None = Query(None, max_length=100),
    db: AsyncSession = Depends(get_db),
):
    """List forum threads with pagination and optional title search."""
    stmt = select(ForumThread)
    count_stmt = select(func.count(ForumThread.id))

    if search and search.strip():
        pattern = f"%{search.strip()}%"
        stmt = stmt.where(ForumThread.title.ilike(pattern))
        count_stmt = count_stmt.where(ForumThread.title.ilike(pattern))

    total = int((await db.execute(count_stmt)).scalar_one() or 0)
    offset = (page - 1) * page_size

    rows = (
        await db.execute(
            stmt.order_by(ForumThread.created_at.desc()).offset(offset).limit(page_size)
        )
    ).scalars().all()

    items = [_to_thread_response(t, post_count=len(getattr(t, "posts", []) or [])) for t in rows]
    return ForumThreadListResponse(
        items=items,
        total=total,
        page=page,
        page_size=page_size,
    )


@router.post("/threads", response_model=ForumThreadDetailResponse, status_code=status.HTTP_201_CREATED)
async def create_thread(
    payload: ForumThreadCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Create a new discussion thread (optionally with an initial post)."""
    if getattr(current_user, "is_forum_banned", False):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User is banned from posting in the community forum",
        )

    now = datetime.now(timezone.utc)
    thread = ForumThread(
        author_id=current_user.id,
        title=payload.title.strip(),
        category=payload.category.strip(),
        is_locked=False,
        created_at=now,
        updated_at=now,
    )
    db.add(thread)
    await db.flush()

    created_posts: list[ForumPostResponse] = []
    if payload.initial_content and payload.initial_content.strip():
        first_post = ForumPost(
            thread_id=thread.id,
            author_id=current_user.id,
            content=payload.initial_content.strip(),
            is_edited=False,
            created_at=now,
            updated_at=now,
        )
        db.add(first_post)
        await db.flush()
        created_posts.append(_to_post_response(first_post))

    await db.commit()

    thread_resp = _to_thread_response(thread, post_count=len(created_posts))
    await forum_ws_manager.broadcast(
        {"type": "thread_created", "thread": thread_resp.model_dump(mode="json")}
    )

    return ForumThreadDetailResponse(
        **thread_resp.model_dump(),
        posts=created_posts,
    )


@router.get("/threads/{thread_id}", response_model=ForumThreadDetailResponse)
async def get_thread_detail(
    thread_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
):
    """Fetch a single thread and its chronological posts."""
    thread_res = await db.execute(
        select(ForumThread).where(ForumThread.id == thread_id)
    )
    thread = thread_res.scalar_one_or_none()
    if thread is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Thread not found")

    posts_res = await db.execute(
        select(ForumPost)
        .where(ForumPost.thread_id == thread_id)
        .order_by(ForumPost.created_at.asc())
    )
    posts = posts_res.scalars().all()
    post_items = [_to_post_response(p) for p in posts]
    thread_resp = _to_thread_response(thread, post_count=len(post_items))

    return ForumThreadDetailResponse(
        **thread_resp.model_dump(),
        posts=post_items,
    )


@router.post(
    "/threads/{thread_id}/posts",
    response_model=ForumPostResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_post(
    thread_id: uuid.UUID,
    payload: ForumPostCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Add a reply post to an existing forum thread and broadcast over /ws/forum."""
    if getattr(current_user, "is_forum_banned", False):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="User is banned from posting in the community forum",
        )

    thread_res = await db.execute(
        select(ForumThread).where(ForumThread.id == thread_id)
    )
    thread = thread_res.scalar_one_or_none()
    if thread is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Thread not found")
    if thread.is_locked:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Thread is locked")

    now = datetime.now(timezone.utc)
    post = ForumPost(
        thread_id=thread_id,
        author_id=current_user.id,
        content=payload.content.strip(),
        is_edited=False,
        created_at=now,
        updated_at=now,
    )
    db.add(post)
    await db.commit()

    post_resp = _to_post_response(post)
    await forum_ws_manager.broadcast(
        {
            "type": "post_created",
            "thread_id": str(thread_id),
            "post": post_resp.model_dump(mode="json"),
        }
    )
    return post_resp


@router.patch("/posts/{post_id}", response_model=ForumPostResponse)
async def update_post(
    post_id: uuid.UUID,
    payload: ForumPostUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Edit a forum post. Allowed for the original author or a moderator/admin."""
    res = await db.execute(select(ForumPost).where(ForumPost.id == post_id))
    post = res.scalar_one_or_none()
    if post is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")

    if post.author_id != current_user.id and not _is_moderator(current_user):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to edit another user's post",
        )

    post.content = payload.content.strip()
    post.is_edited = True
    post.updated_at = datetime.now(timezone.utc)
    db.add(post)
    await db.commit()

    post_resp = _to_post_response(post)
    await forum_ws_manager.broadcast(
        {
            "type": "post_updated",
            "thread_id": str(post.thread_id),
            "post": post_resp.model_dump(mode="json"),
        }
    )
    return post_resp


@router.delete("/posts/{post_id}", status_code=status.HTTP_200_OK)
async def delete_post(
    post_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Delete a forum post. Allowed for the original author or a moderator/admin."""
    res = await db.execute(select(ForumPost).where(ForumPost.id == post_id))
    post = res.scalar_one_or_none()
    if post is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")

    if post.author_id != current_user.id and not _is_moderator(current_user):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to delete another user's post",
        )

    thread_id = post.thread_id
    await db.delete(post)
    await db.commit()

    await forum_ws_manager.broadcast(
        {
            "type": "post_deleted",
            "thread_id": str(thread_id),
            "post_id": str(post_id),
        }
    )
    return {"status": "deleted", "post_id": str(post_id)}

