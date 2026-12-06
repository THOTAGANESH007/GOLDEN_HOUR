from datetime import datetime
import uuid

from pydantic import BaseModel, Field, model_validator


class AdminPushRequest(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    body: str = Field(..., min_length=1, max_length=2000)
    category: str = Field(default="system_update", max_length=64)
    target_user_ids: list[uuid.UUID] = Field(default_factory=list)
    broadcast_all: bool = False

    @model_validator(mode="after")
    def _validate_target(self) -> "AdminPushRequest":
        if not self.title.strip():
            raise ValueError("title must not be empty")
        if not self.body.strip():
            raise ValueError("body must not be empty")
        if not self.broadcast_all and len(self.target_user_ids) == 0:
            raise ValueError("At least one target user or broadcast_all=True is required")
        return self


class AdminNotificationLogItem(BaseModel):
    id: uuid.UUID
    admin_id: uuid.UUID | None = None
    tenant_id: uuid.UUID | None = None
    title: str
    body: str
    category: str
    recipient_user_ids: list[str] = Field(default_factory=list)
    broadcast_all: bool
    target_count: int
    sent_count: int
    failed_count: int
    delivery_status: str
    created_at: datetime


class AdminNotificationHistoryResponse(BaseModel):
    items: list[AdminNotificationLogItem]
    total: int
    page: int
    page_size: int
