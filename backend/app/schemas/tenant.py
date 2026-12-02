from datetime import datetime
from typing import Literal, Optional
import uuid

from pydantic import BaseModel, Field


TenantStatusType = Literal["active", "suspended", "pending"]


class TenantAdminSummary(BaseModel):
    id: uuid.UUID
    phone: Optional[str] = None
    email: Optional[str] = None
    role: str

    model_config = {"from_attributes": True}


class TenantCreate(BaseModel):
    name: str = Field(..., min_length=2, max_length=200)
    domain: str = Field(..., min_length=2, max_length=255)
    status: TenantStatusType = "active"
    admin_user_id: Optional[uuid.UUID] = None
    admin_email: Optional[str] = None


class TenantUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=2, max_length=200)
    domain: Optional[str] = Field(None, min_length=2, max_length=255)
    status: Optional[TenantStatusType] = None
    admin_user_id: Optional[uuid.UUID] = None
    admin_email: Optional[str] = None


class TenantResponse(BaseModel):
    id: uuid.UUID
    name: str
    domain: str
    status: str
    user_count: int = 0
    admins: list[TenantAdminSummary] = []
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class TenantListResponse(BaseModel):
    items: list[TenantResponse]
    total: int

