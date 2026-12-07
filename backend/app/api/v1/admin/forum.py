"""
Admin & Moderator endpoints for Community Forum (Phase 3):
- DELETE /api/v1/admin/forum/posts/{post_id}
- PATCH  /api/v1/admin/forum/posts/{post_id}
- POST   /api/v1/admin/forum/users/{user_id}/ban
- POST   /api/v1/admin/forum/users/{user_id}/unban
"""
from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.forum import MODERATOR_ROLES, _to_post_response, forum_ws_manager
from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.forum_post import ForumPost
from app.models.user import User
from app.schemas.forum import ForumBanResponse, ForumPostResponse, ForumPostUpdate
from app.services import audit_service

router = APIRouter(prefix="/admin/forum", tags=["Admin Forum Moderation"])


async def require_moderator(current_user: User = Depends(get_current_user)) -> User:
    if getattr(current_user, "role", "user") not in MODERATOR_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Moderator or admin privileges required",
        )
    return current_user


@router.patch("/posts/{post_id}", response_model=ForumPostResponse)
async def moderator_edit_post(
    post_id: uuid.UUID,
    payload: ForumPostUpdate,
    request: Request,
    moderator: User = Depends(require_moderator),
    db: AsyncSession = Depends(get_db),
):
    """Moderator edit any forum post."""
    res = await db.execute(select(ForumPost).where(ForumPost.id == post_id))
    post = res.scalar_one_or_none()
    if post is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")

    post.content = payload.content.strip()
    post.is_edited = True
    post.updated_at = datetime.now(timezone.utc)
    db.add(post)
    await audit_service.record_admin_action(
        db,
        moderator,
        action="forum.post_edit",
        resource="forum_post",
        resource_id=str(post.id),
        request=request,
    )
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
async def moderator_delete_post(
    post_id: uuid.UUID,
    request: Request,
    moderator: User = Depends(require_moderator),
    db: AsyncSession = Depends(get_db),
):
    """Moderator delete any forum post."""
    res = await db.execute(select(ForumPost).where(ForumPost.id == post_id))
    post = res.scalar_one_or_none()
    if post is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Post not found")

    thread_id = post.thread_id
    await db.delete(post)
    await audit_service.record_admin_action(
        db,
        moderator,
        action="forum.post_delete",
        resource="forum_post",
        resource_id=str(post_id),
        details={"thread_id": str(thread_id)},
        request=request,
    )
    await db.commit()

    await forum_ws_manager.broadcast(
        {
            "type": "post_deleted",
            "thread_id": str(thread_id),
            "post_id": str(post_id),
        }
    )
    return {"status": "deleted", "post_id": str(post_id), "moderated_by": str(moderator.id)}


@router.post("/users/{user_id}/ban", response_model=ForumBanResponse)
async def ban_forum_user(
    user_id: uuid.UUID,
    request: Request,
    moderator: User = Depends(require_moderator),
    db: AsyncSession = Depends(get_db),
):
    """Ban a user from creating forum threads or posts."""
    res = await db.execute(select(User).where(User.id == user_id))
    target = res.scalar_one_or_none()
    if target is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    target.is_forum_banned = True
    db.add(target)
    await audit_service.record_admin_action(
        db,
        moderator,
        action="forum.user_ban",
        resource="user",
        resource_id=str(target.id),
        request=request,
    )
    await db.commit()
    return ForumBanResponse(
        user_id=target.id,
        is_forum_banned=True,
        reason="Banned by moderator",
    )


@router.post("/users/{user_id}/unban", response_model=ForumBanResponse)
async def unban_forum_user(
    user_id: uuid.UUID,
    request: Request,
    moderator: User = Depends(require_moderator),
    db: AsyncSession = Depends(get_db),
):
    """Restore a banned user's forum posting privileges."""
    res = await db.execute(select(User).where(User.id == user_id))
    target = res.scalar_one_or_none()
    if target is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    target.is_forum_banned = False
    db.add(target)
    await audit_service.record_admin_action(
        db,
        moderator,
        action="forum.user_unban",
        resource="user",
        resource_id=str(target.id),
        request=request,
    )
    await db.commit()
    return ForumBanResponse(
        user_id=target.id,
        is_forum_banned=False,
        reason="Unbanned by moderator",
    )

