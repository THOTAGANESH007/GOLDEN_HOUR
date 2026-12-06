from datetime import datetime
from enum import Enum
from typing import Any

from pydantic import BaseModel, Field


class TimelineEventType(str, Enum):
    PROFILE_UPDATE = "PROFILE_UPDATE"
    DOCUMENT_UPLOAD = "DOCUMENT_UPLOAD"
    QR_SCAN = "QR_SCAN"
    SOS_TRIGGER = "SOS_TRIGGER"
    MEDICATION_CHANGE = "MEDICATION_CHANGE"


class TimelineEventSchema(BaseModel):
    id: str
    event_type: TimelineEventType
    title: str
    description: str
    timestamp: datetime
    source_id: str | None = None
    metadata: dict[str, Any] = Field(default_factory=dict)


class TimelineResponse(BaseModel):
    items: list[TimelineEventSchema] = Field(default_factory=list)
    total: int
    page: int
    per_page: int
    has_more: bool
