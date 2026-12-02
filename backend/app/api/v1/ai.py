"""
AI-Powered Emergency Guidance endpoints (Phase 2):
- POST /api/v1/ai/guidance (rate-limited to 10 requests per user per hour)
"""
from collections import defaultdict, deque
from datetime import datetime, timedelta, timezone
import logging

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.ai_guidance_log import AiGuidanceLog
from app.models.user import User
from app.schemas.ai_guidance import AiGuidanceRequest, AiGuidanceResponse
from app.services.gemini_service import (
    SAFETY_DISCLAIMER,
    generate_emergency_guidance,
)

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/ai", tags=["AI Emergency Guidance"])

MAX_AI_REQUESTS_PER_HOUR = 10
_RATE_WINDOW = timedelta(hours=1)
_user_request_timestamps: dict[str, deque[datetime]] = defaultdict(deque)


def reset_ai_rate_limiter() -> None:
    """Clear per-user rate limit history (primarily for unit tests)."""
    _user_request_timestamps.clear()


def _enforce_user_hourly_limit(user_id: str) -> int:
    """
    Enforce a sliding 1-hour limit of 10 requests per user.
    Returns remaining quota after counting the current request.
    """
    now = datetime.now(timezone.utc)
    cutoff = now - _RATE_WINDOW
    bucket = _user_request_timestamps[user_id]

    while bucket and bucket[0] < cutoff:
        bucket.popleft()

    if len(bucket) >= MAX_AI_REQUESTS_PER_HOUR:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Rate limit exceeded: maximum 10 AI guidance requests per hour.",
        )

    bucket.append(now)
    return MAX_AI_REQUESTS_PER_HOUR - len(bucket)


@router.post("/guidance", response_model=AiGuidanceResponse, status_code=status.HTTP_200_OK)
async def get_emergency_guidance(
    payload: AiGuidanceRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Analyze an emergency situation description via Gemini API (with offline fallback),
    enforce 10 req/hour per-user rate limiting, and persist an audit record in ai_guidance_log.
    """
    remaining = _enforce_user_hourly_limit(str(current_user.id))

    result = await generate_emergency_guidance(payload.situation)
    now = datetime.now(timezone.utc)

    log_entry = AiGuidanceLog(
        user_id=current_user.id,
        situation=payload.situation,
        guidance_summary=result.summary,
        steps_count=len(result.steps),
        source=result.source,
        is_fallback=result.is_fallback,
        created_at=now,
    )
    db.add(log_entry)
    await db.commit()
    await db.refresh(log_entry)

    return AiGuidanceResponse(
        log_id=log_entry.id,
        situation=payload.situation,
        summary=result.summary,
        steps=result.steps,
        warning_signs=result.warning_signs,
        call_emergency_immediately=result.call_emergency_immediately,
        disclaimer=SAFETY_DISCLAIMER,
        source=result.source,
        is_fallback=result.is_fallback,
        remaining_requests_this_hour=remaining,
        created_at=log_entry.created_at or now,
    )

