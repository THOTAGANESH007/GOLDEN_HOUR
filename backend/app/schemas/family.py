from datetime import date, datetime
from typing import Literal
import uuid

from pydantic import BaseModel, Field, field_validator


class FamilyInviteRequest(BaseModel):
    contact: str = Field(..., min_length=3, max_length=255)
    name: str | None = Field(default=None, max_length=200)
    role: Literal["viewer", "guardian"] = "viewer"

    @field_validator("contact")
    @classmethod
    def validate_contact(cls, v: str) -> str:
        cleaned = v.strip()
        if "@" not in cleaned and not any(ch.isdigit() for ch in cleaned):
            raise ValueError("Provide a valid phone number or email address")
        return cleaned.lower() if "@" in cleaned else cleaned


class FamilyLinkResponse(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    member_id: uuid.UUID | None = None
    invited_contact: str
    invited_name: str | None = None
    role: Literal["viewer", "guardian"]
    status: Literal["pending", "active", "declined"]
    invited_at: datetime
    accepted_at: datetime | None = None
    invite_url: str | None = None
    owner_name: str | None = None
    owner_blood_group: str | None = None
    owner_qr_uid: str | None = None

    model_config = {"from_attributes": True}


class FamilyScanSummary(BaseModel):
    id: uuid.UUID
    qr_uid: str
    scanned_at: datetime
    location_area: str | None = None
    google_maps_url: str | None = None
    responder_name: str | None = None
    responder_hospital: str | None = None


class FamilyLocationSummary(BaseModel):
    latitude: float
    longitude: float
    timestamp: str
    is_sharing: bool = True


class FamilySharedProfileResponse(BaseModel):
    user_id: uuid.UUID
    role: Literal["viewer", "guardian"]
    qr_uid: str | None = None
    full_name: str | None = None
    date_of_birth: date | None = None
    gender: str | None = None
    photo_url: str | None = None
    blood_group: str | None = None
    allergies: list[str] = Field(default_factory=list)
    chronic_conditions: list[str] = Field(default_factory=list)
    medications: list[dict] = Field(default_factory=list)
    doctor_name: str | None = None
    doctor_phone: str | None = None
    recent_scans: list[FamilyScanSummary] = Field(default_factory=list)
    live_location: FamilyLocationSummary | None = None
