"""
Pydantic schemas for AI-Powered Emergency Guidance endpoints (Phase 2).
"""
import uuid
from datetime import datetime

from pydantic import BaseModel, Field, field_validator


class AiGuidanceRequest(BaseModel):
    situation: str = Field(
        ...,
        min_length=3,
        max_length=1000,
        description="Description of the emergency situation",
    )

    @field_validator("situation")
    @classmethod
    def validate_non_empty_situation(cls, v: str) -> str:
        cleaned = v.strip()
        if len(cleaned) < 3:
            raise ValueError("Situation description must contain at least 3 non-whitespace characters")
        return cleaned


class AiGuidanceResponse(BaseModel):
    log_id: uuid.UUID
    situation: str
    summary: str
    steps: list[str]
    warning_signs: list[str]
    call_emergency_immediately: bool = True
    disclaimer: str
    source: str
    is_fallback: bool
    remaining_requests_this_hour: int
    created_at: datetime

