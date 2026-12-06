from datetime import datetime
import uuid

from pydantic import BaseModel, Field


class AdminUserListItem(BaseModel):
    id: uuid.UUID
    email: str | None = None
    phone: str | None = None
    full_name: str | None = None
    role: str
    is_active: bool = True
    deleted_at: datetime | None = None
    tenant_id: uuid.UUID | None = None
    created_at: datetime


class AdminUserListResponse(BaseModel):
    items: list[AdminUserListItem]
    total: int
    page: int
    page_size: int


class AdminUserStatsResponse(BaseModel):
    total_users: int
    active_users: int
    new_this_week: int
    soft_deleted_users: int = 0


class AdminProfileSummary(BaseModel):
    id: uuid.UUID
    full_name: str | None = None
    blood_group: str | None = None
    qr_uid: str | None = None
    qr_is_active: bool = True
    allergies: list[str] = Field(default_factory=list)
    chronic_conditions: list[str] = Field(default_factory=list)
    wizard_completed: bool = False


class AdminContactSummary(BaseModel):
    id: uuid.UUID
    name: str
    relation: str
    phone: str
    notify_on_scan: bool = True


class AdminDocumentSummary(BaseModel):
    id: uuid.UUID
    file_name: str
    file_type: str
    mime_type: str
    file_size_bytes: int
    uploaded_at: datetime


class AdminUserDetailResponse(BaseModel):
    id: uuid.UUID
    email: str | None = None
    phone: str | None = None
    role: str
    is_active: bool = True
    deleted_at: datetime | None = None
    consent_given: bool = False
    consent_timestamp: datetime | None = None
    tenant_id: uuid.UUID | None = None
    created_at: datetime
    profile: AdminProfileSummary | None = None
    emergency_contacts: list[AdminContactSummary] = Field(default_factory=list)
    documents: list[AdminDocumentSummary] = Field(default_factory=list)


class AdminUserUpdateRequest(BaseModel):
    role: str | None = None
    is_active: bool | None = None


class AdminUserDeleteResponse(BaseModel):
    status: str = "soft_deleted"
    user_id: uuid.UUID
    deleted_at: datetime
