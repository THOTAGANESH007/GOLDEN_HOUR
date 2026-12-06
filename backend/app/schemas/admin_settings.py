from datetime import datetime
import uuid

from pydantic import BaseModel, Field


class SystemSettingItem(BaseModel):
    id: uuid.UUID
    key: str
    value: str
    value_type: str
    description: str | None = None
    updated_at: datetime


class SystemSettingListResponse(BaseModel):
    items: list[SystemSettingItem] = Field(default_factory=list)


class SystemSettingUpdateRequest(BaseModel):
    value: str | bool | int
    value_type: str | None = None
    description: str | None = None
