from datetime import datetime
from typing import Any
import uuid

from pydantic import BaseModel, Field


class AdminAuditItem(BaseModel):
    id: uuid.UUID
    admin_id: uuid.UUID | None = None
    admin_email: str | None = None
    action: str
    resource_type: str
    resource_id: str | None = None
    details: dict[str, Any] = Field(default_factory=dict)
    ip_address: str | None = None
    user_agent: str | None = None
    created_at: datetime


class AdminAuditListResponse(BaseModel):
    items: list[AdminAuditItem] = Field(default_factory=list)
    total: int
    page: int
    page_size: int
