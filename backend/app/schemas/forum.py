"""
Pydantic schemas for Community Forum & Moderation (Phase 3).
"""
import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class ForumThreadCreate(BaseModel):
    title: str = Field(..., min_length=3, max_length=200)
    category: str = Field(default="general", min_length=2, max_length=64)
    initial_content: str | None = Field(default=None, max_length=5000)


class ForumThreadResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    author_id: uuid.UUID
    title: str
    category: str
    is_locked: bool
    post_count: int = 0
    created_at: datetime
    updated_at: datetime


class ForumPostCreate(BaseModel):
    content: str = Field(..., min_length=1, max_length=5000)


class ForumPostUpdate(BaseModel):
    content: str = Field(..., min_length=1, max_length=5000)


class ForumPostResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    thread_id: uuid.UUID
    author_id: uuid.UUID
    content: str
    is_edited: bool
    created_at: datetime
    updated_at: datetime


class ForumThreadDetailResponse(ForumThreadResponse):
    posts: list[ForumPostResponse] = Field(default_factory=list)


class ForumThreadListResponse(BaseModel):
    items: list[ForumThreadResponse]
    total: int
    page: int
    page_size: int


class ForumBanResponse(BaseModel):
    user_id: uuid.UUID
    is_forum_banned: bool
    reason: str | None = None

