from datetime import datetime
import uuid

from pydantic import BaseModel, Field


class AdminDocumentItem(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    user_email: str | None = None
    user_name: str | None = None
    file_name: str
    file_type: str
    mime_type: str
    file_size_bytes: int
    uploaded_at: datetime


class AdminDocumentListResponse(BaseModel):
    items: list[AdminDocumentItem]
    total: int
    page: int
    page_size: int


class AdminDocumentDetailResponse(AdminDocumentItem):
    storage_path: str
    download_url: str


class AdminDocumentDeleteResponse(BaseModel):
    status: str = "deleted"
    document_id: uuid.UUID


class AdminQrItem(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    qr_uid: str
    qr_is_active: bool
    owner_name: str | None = None
    owner_email: str | None = None
    scan_count: int = 0
    last_scanned_at: datetime | None = None


class AdminQrListResponse(BaseModel):
    items: list[AdminQrItem]
    total: int
    page: int
    page_size: int


class AdminQrScanLocation(BaseModel):
    id: uuid.UUID
    responder_name: str | None = None
    responder_hospital: str | None = None
    location_area: str | None = None
    latitude: float | None = None
    longitude: float | None = None
    scanned_at: datetime


class AdminQrStatsResponse(BaseModel):
    id: uuid.UUID
    qr_uid: str
    qr_is_active: bool
    scan_count: int
    last_scanned_at: datetime | None = None
    locations: list[AdminQrScanLocation] = Field(default_factory=list)


class AdminQrActionResponse(BaseModel):
    id: uuid.UUID
    qr_uid: str
    qr_is_active: bool
    message: str
