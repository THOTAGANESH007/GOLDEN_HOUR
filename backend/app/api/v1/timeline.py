"""
Incident & Safety History Timeline API endpoint (Phase 14):
- GET /api/v1/timeline?page=&per_page=&event_type=
"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.user import User
from app.schemas.timeline import TimelineEventType, TimelineResponse
from app.services import timeline_service

router = APIRouter(prefix="/timeline", tags=["Incident & Safety Timeline"])


@router.get("", response_model=TimelineResponse)
async def get_safety_timeline(
    page: int = Query(default=1, ge=1),
    per_page: int = Query(default=20, ge=1, le=100),
    event_type: TimelineEventType | None = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await timeline_service.get_user_timeline(
        db,
        current_user.id,
        page=page,
        per_page=per_page,
        event_type=event_type,
    )
