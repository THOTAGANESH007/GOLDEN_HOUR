from datetime import datetime
from typing import Optional
import uuid

from pydantic import BaseModel, Field


class SosTriggerRequest(BaseModel):
    lat: Optional[float] = Field(None, ge=-90.0, le=90.0)
    lon: Optional[float] = Field(None, ge=-180.0, le=180.0)
    battery_percent: Optional[int] = Field(None, ge=0, le=100)
    profile_link: Optional[str] = None


class SosCancelRequest(BaseModel):
    sos_event_id: Optional[uuid.UUID] = None
    reason: Optional[str] = "False alarm"


class SosEventResponse(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    lat: Optional[float] = None
    lon: Optional[float] = None
    battery_percent: Optional[int] = None
    profile_link: Optional[str] = None
    maps_url: Optional[str] = None
    status: str
    triggered_at: datetime
    resolved_at: Optional[datetime] = None
    grace_seconds_remaining: int = 0
    notified_contacts: int = 0

    model_config = {"from_attributes": True}

