from datetime import datetime
import re
from typing import Literal
import uuid

from pydantic import BaseModel, Field, field_validator


_TIME_PATTERN = re.compile(r"^([01]\d|2[0-3]):[0-5]\d$")


def _normalize_times(values: list[str]) -> list[str]:
    if not values:
        raise ValueError("At least one reminder time (HH:MM) is required")
    normalized: list[str] = []
    for raw in values:
        val = raw.strip()
        if not _TIME_PATTERN.match(val):
            raise ValueError(f"Invalid time '{raw}'. Expected 24-hour HH:MM format")
        if val not in normalized:
            normalized.append(val)
    return sorted(normalized)


def _normalize_days(values: list[int]) -> list[int]:
    if not values:
        raise ValueError("At least one weekday (1=Mon..7=Sun) is required")
    cleaned: list[int] = []
    for day in values:
        if day < 1 or day > 7:
            raise ValueError(f"Invalid weekday {day}. Must be between 1 and 7")
        if day not in cleaned:
            cleaned.append(day)
    return sorted(cleaned)


class MedicationReminderCreate(BaseModel):
    medication_name: str = Field(..., min_length=1, max_length=200)
    dosage: str | None = Field(default=None, max_length=120)
    times: list[str] = Field(..., min_length=1)
    days: list[int] = Field(default_factory=lambda: [1, 2, 3, 4, 5, 6, 7])
    snooze_minutes: int = Field(default=15, ge=5, le=120)
    is_active: bool = True

    @field_validator("medication_name")
    @classmethod
    def validate_name(cls, v: str) -> str:
        cleaned = v.strip()
        if not cleaned:
            raise ValueError("medication_name cannot be empty")
        return cleaned

    @field_validator("times")
    @classmethod
    def validate_times(cls, v: list[str]) -> list[str]:
        return _normalize_times(v)

    @field_validator("days")
    @classmethod
    def validate_days(cls, v: list[int]) -> list[int]:
        return _normalize_days(v)


class MedicationReminderUpdate(BaseModel):
    medication_name: str | None = Field(default=None, min_length=1, max_length=200)
    dosage: str | None = Field(default=None, max_length=120)
    times: list[str] | None = None
    days: list[int] | None = None
    snooze_minutes: int | None = Field(default=None, ge=5, le=120)
    is_active: bool | None = None

    @field_validator("medication_name")
    @classmethod
    def validate_name(cls, v: str | None) -> str | None:
        if v is None:
            return None
        cleaned = v.strip()
        if not cleaned:
            raise ValueError("medication_name cannot be empty")
        return cleaned

    @field_validator("times")
    @classmethod
    def validate_times(cls, v: list[str] | None) -> list[str] | None:
        if v is None:
            return None
        return _normalize_times(v)

    @field_validator("days")
    @classmethod
    def validate_days(cls, v: list[int] | None) -> list[int] | None:
        if v is None:
            return None
        return _normalize_days(v)


class MedicationLogCreate(BaseModel):
    status: Literal["taken", "snoozed", "skipped"] = "taken"
    scheduled_time: str | None = Field(default=None, max_length=16)
    taken_at: datetime | None = None
    notes: str | None = Field(default=None, max_length=500)


class MedicationLogResponse(BaseModel):
    id: uuid.UUID
    reminder_id: uuid.UUID
    user_id: uuid.UUID
    status: str
    scheduled_time: str | None = None
    taken_at: datetime
    notes: str | None = None

    model_config = {"from_attributes": True}


class MedicationReminderResponse(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    medication_name: str
    dosage: str | None = None
    times: list[str]
    days: list[int]
    snooze_minutes: int
    is_active: bool
    created_at: datetime
    updated_at: datetime
    logs: list[MedicationLogResponse] = Field(default_factory=list)

    model_config = {"from_attributes": True}
