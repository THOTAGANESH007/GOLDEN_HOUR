"""
Pydantic schemas for Wearable Integration endpoints (Phase 1).
"""
import uuid
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class WearableRegisterRequest(BaseModel):
    token: str = Field(..., min_length=4, max_length=512, description="Wearable push/device token")
    platform: Literal["wear_os", "watch_os"] = Field(
        default="wear_os",
        description="Wearable OS platform",
    )
    device_name: str | None = Field(
        default=None,
        max_length=120,
        description="Human-readable watch model name",
    )


class WearableDeviceResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    user_id: uuid.UUID
    token: str
    platform: str
    device_name: str | None = None
    is_active: bool
    registered_at: datetime
    last_seen_at: datetime


class WearableSosRequest(BaseModel):
    device_id: uuid.UUID | None = Field(default=None, description="Optional paired wearable ID")
    latitude: float | None = Field(default=None, ge=-90.0, le=90.0)
    longitude: float | None = Field(default=None, ge=-180.0, le=180.0)
    trigger_source: str = Field(default="hardware_button", max_length=64)


class WearableSosResponse(BaseModel):
    status: str
    scan_event_id: uuid.UUID
    qr_uid: str
    notified_contacts: int
    wearable_sync_sent: int
    maps_url: str | None = None
    triggered_at: datetime


class WearableProfileSummaryResponse(BaseModel):
    qr_uid: str
    qr_url: str
    qr_is_active: bool
    full_name: str | None = None
    blood_group: str | None = None
    allergies: list[str] = Field(default_factory=list)
    primary_contact_name: str | None = None
    primary_contact_phone: str | None = None

