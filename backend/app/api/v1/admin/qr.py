"""
Admin QR Management endpoints (Admin Panel Phase 4):
- GET  /api/v1/admin/qr
- POST /api/v1/admin/qr/{qr_id}/revoke
- POST /api/v1/admin/qr/{qr_id}/regenerate
- GET  /api/v1/admin/qr/{qr_id}/stats
"""
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.schemas.admin_documents_qr import (
    AdminQrActionResponse,
    AdminQrItem,
    AdminQrListResponse,
    AdminQrScanLocation,
    AdminQrStatsResponse,
)
from app.services import audit_service, qr_service

router = APIRouter(prefix="/admin/qr", tags=["Admin QR"])


def _scope_profile_stmt(stmt, current_admin: User):
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        stmt = stmt.where(Profile.tenant_id == admin_tenant)
    return stmt.execution_options(bypass_tenant_filter=True)


async def _find_profile_by_id(
    db: AsyncSession, target_id: uuid.UUID, current_admin: User
) -> Profile:
    stmt = _scope_profile_stmt(
        select(Profile).where(
            or_(Profile.id == target_id, Profile.user_id == target_id)
        ),
        current_admin,
    )
    profile = (await db.execute(stmt)).scalar_one_or_none()
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="QR profile not found",
        )
    return profile


@router.get("", response_model=AdminQrListResponse)
async def list_qr_codes(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    search: str | None = Query(None, max_length=120),
    active_only: bool | None = Query(None),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """List all user QR codes along with scan counts and last scan timestamps."""
    filters = [Profile.qr_uid.is_not(None)]
    if active_only is not None:
        filters.append(Profile.qr_is_active.is_(active_only))
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                Profile.qr_uid.ilike(pattern),
                Profile.full_name.ilike(pattern),
                Profile.user.has(User.email.ilike(pattern)),
            )
        )

    count_stmt = _scope_profile_stmt(
        select(func.count(Profile.id)).where(*filters), current_admin
    )
    total = int((await db.execute(count_stmt)).scalar() or 0)

    list_stmt = _scope_profile_stmt(
        select(Profile)
        .options(selectinload(Profile.user))
        .where(*filters)
        .order_by(Profile.created_at.desc())
        .offset((page - 1) * page_size)
        .limit(page_size),
        current_admin,
    )
    profiles = (await db.execute(list_stmt)).scalars().all()

    uids = [p.qr_uid for p in profiles if p.qr_uid]
    scan_stats_map: dict[str, tuple[int, object]] = {}
    if uids:
        agg_stmt = (
            select(
                ScanEvent.qr_uid,
                func.count(ScanEvent.id),
                func.max(ScanEvent.scanned_at),
            )
            .where(ScanEvent.qr_uid.in_(uids))
            .group_by(ScanEvent.qr_uid)
            .execution_options(bypass_tenant_filter=True)
        )
        for uid_val, cnt_val, last_val in (await db.execute(agg_stmt)).all():
            scan_stats_map[uid_val] = (int(cnt_val or 0), last_val)

    items = []
    for p in profiles:
        cnt, last_at = scan_stats_map.get(p.qr_uid or "", (0, None))
        owner = getattr(p, "user", None)
        items.append(
            AdminQrItem(
                id=p.id,
                user_id=p.user_id,
                qr_uid=p.qr_uid or "",
                qr_is_active=bool(p.qr_is_active),
                owner_name=p.full_name,
                owner_email=getattr(owner, "email", None) if owner else None,
                scan_count=cnt,
                last_scanned_at=last_at,
            )
        )

    return AdminQrListResponse(
        items=items,
        total=total,
        page=page,
        page_size=page_size,
    )


@router.post("/{qr_id}/revoke", response_model=AdminQrActionResponse)
async def revoke_qr_code(
    qr_id: uuid.UUID,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Invalidate an active QR code so public scan endpoints reject it."""
    profile = await _find_profile_by_id(db, qr_id, current_admin)
    profile.qr_is_active = False
    db.add(profile)
    await audit_service.record_admin_action(
        db,
        current_admin,
        action="qr.revoke",
        resource="qr_code",
        resource_id=str(profile.id),
        details={"qr_uid": profile.qr_uid, "user_id": str(profile.user_id)},
        request=request,
    )
    await db.commit()
    return AdminQrActionResponse(
        id=profile.id,
        qr_uid=profile.qr_uid or "",
        qr_is_active=False,
        message="QR code revoked cleanly",
    )


@router.post("/{qr_id}/regenerate", response_model=AdminQrActionResponse)
async def regenerate_qr_code(
    qr_id: uuid.UUID,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Assign a new unique QR UID to the profile, invalidating the old UID."""
    profile = await _find_profile_by_id(db, qr_id, current_admin)
    old_uid = profile.qr_uid
    profile = await qr_service.regenerate_qr(db, profile)
    profile.qr_is_active = True
    db.add(profile)
    await audit_service.record_admin_action(
        db,
        current_admin,
        action="qr.regenerate",
        resource="qr_code",
        resource_id=str(profile.id),
        details={"old_uid": old_uid, "new_uid": profile.qr_uid},
        request=request,
    )
    await db.commit()
    return AdminQrActionResponse(
        id=profile.id,
        qr_uid=profile.qr_uid or "",
        qr_is_active=True,
        message="New QR UID issued",
    )


@router.get("/{qr_id}/stats", response_model=AdminQrStatsResponse)
async def get_qr_stats(
    qr_id: uuid.UUID,
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return scan count, last scanned time, and recent responder scan locations."""
    profile = await _find_profile_by_id(db, qr_id, current_admin)

    events_stmt = (
        select(ScanEvent)
        .where(ScanEvent.user_id == profile.user_id)
        .order_by(ScanEvent.scanned_at.desc())
        .limit(25)
        .execution_options(bypass_tenant_filter=True)
    )
    events = (await db.execute(events_stmt)).scalars().all()

    count_stmt = (
        select(func.count(ScanEvent.id))
        .where(ScanEvent.user_id == profile.user_id)
        .execution_options(bypass_tenant_filter=True)
    )
    total_scans = int((await db.execute(count_stmt)).scalar() or 0)

    locations = [
        AdminQrScanLocation(
            id=ev.id,
            responder_name=ev.responder_name,
            responder_hospital=ev.responder_hospital,
            location_area=ev.location_area,
            latitude=ev.latitude,
            longitude=ev.longitude,
            scanned_at=ev.scanned_at,
        )
        for ev in events
    ]
    last_scanned_at = locations[0].scanned_at if locations else None

    return AdminQrStatsResponse(
        id=profile.id,
        qr_uid=profile.qr_uid or "",
        qr_is_active=bool(profile.qr_is_active),
        scan_count=total_scans,
        last_scanned_at=last_scanned_at,
        locations=locations,
    )
