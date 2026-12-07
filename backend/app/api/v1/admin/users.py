"""
Admin User Management endpoints (Admin Panel Phase 3):
- GET    /api/v1/admin/users/stats
- GET    /api/v1/admin/users
- GET    /api/v1/admin/users/{user_id}
- PATCH  /api/v1/admin/users/{user_id}
- DELETE /api/v1/admin/users/{user_id}
Access restricted to SUPER_ADMIN and MANAGER roles.
"""
from datetime import datetime, timedelta, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.profile import Profile
from app.models.user import User
from app.services import audit_service
from app.schemas.admin_users import (
    AdminContactSummary,
    AdminDocumentSummary,
    AdminProfileSummary,
    AdminUserDeleteResponse,
    AdminUserDetailResponse,
    AdminUserListItem,
    AdminUserListResponse,
    AdminUserStatsResponse,
    AdminUserUpdateRequest,
)

router = APIRouter(prefix="/admin/users", tags=["Admin Users"])

VALID_USER_ROLES = frozenset(
    {"USER", "VIEWER", "MANAGER", "SUPER_ADMIN", "TENANT_ADMIN", "MODERATOR"}
)


def _scope_filter(stmt, current_admin: User):
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        stmt = stmt.where(User.tenant_id == admin_tenant)
    return stmt.execution_options(bypass_tenant_filter=True)


def _to_list_item(user: User) -> AdminUserListItem:
    profile = getattr(user, "profile", None)
    return AdminUserListItem(
        id=user.id,
        email=user.email,
        phone=user.phone,
        full_name=getattr(profile, "full_name", None) if profile else None,
        role=(getattr(user, "role", "user") or "user").upper(),
        is_active=getattr(user, "is_active", True) is not False,
        deleted_at=getattr(user, "deleted_at", None),
        tenant_id=getattr(user, "tenant_id", None),
        created_at=user.created_at,
    )


@router.get("/stats", response_model=AdminUserStatsResponse)
async def get_user_stats(
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Return total users, active users, new signups in last 7 days, and soft-deleted count."""
    week_ago = datetime.now(timezone.utc) - timedelta(days=7)

    total_stmt = _scope_filter(
        select(func.count(User.id)).where(User.deleted_at.is_(None)),
        current_admin,
    )
    active_stmt = _scope_filter(
        select(func.count(User.id)).where(
            User.deleted_at.is_(None),
            User.is_active.is_(True),
        ),
        current_admin,
    )
    new_stmt = _scope_filter(
        select(func.count(User.id)).where(
            User.deleted_at.is_(None),
            User.created_at >= week_ago,
        ),
        current_admin,
    )
    deleted_stmt = _scope_filter(
        select(func.count(User.id)).where(User.deleted_at.is_not(None)),
        current_admin,
    )

    total_users = int((await db.execute(total_stmt)).scalar() or 0)
    active_users = int((await db.execute(active_stmt)).scalar() or 0)
    new_this_week = int((await db.execute(new_stmt)).scalar() or 0)
    soft_deleted_users = int((await db.execute(deleted_stmt)).scalar() or 0)

    return AdminUserStatsResponse(
        total_users=total_users,
        active_users=active_users,
        new_this_week=new_this_week,
        soft_deleted_users=soft_deleted_users,
    )


@router.get("", response_model=AdminUserListResponse)
async def list_users(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    search: str | None = Query(None, max_length=120),
    role: str | None = Query(None, max_length=32),
    is_active: bool | None = Query(None),
    include_deleted: bool = Query(False),
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Return paginated users list with search, role filter, and status filter."""
    filters = []
    if not include_deleted:
        filters.append(User.deleted_at.is_(None))
    if role:
        normalized_role = role.strip()
        filters.append(
            or_(
                func.upper(User.role) == normalized_role.upper(),
                User.role == normalized_role,
            )
        )
    if is_active is not None:
        filters.append(User.is_active.is_(is_active))
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                User.email.ilike(pattern),
                User.phone.ilike(pattern),
                User.profile.has(Profile.full_name.ilike(pattern)),
            )
        )

    count_stmt = _scope_filter(select(func.count(User.id)).where(*filters), current_admin)
    total = int((await db.execute(count_stmt)).scalar() or 0)

    list_stmt = _scope_filter(
        select(User)
        .options(selectinload(User.profile))
        .where(*filters)
        .order_by(User.created_at.desc())
        .offset((page - 1) * page_size)
        .limit(page_size),
        current_admin,
    )
    rows = (await db.execute(list_stmt)).scalars().all()

    return AdminUserListResponse(
        items=[_to_list_item(u) for u in rows],
        total=total,
        page=page,
        page_size=page_size,
    )


async def _fetch_user_or_404(
    db: AsyncSession,
    user_id: uuid.UUID,
    current_admin: User,
    *,
    with_relations: bool = False,
) -> User:
    stmt = select(User).where(User.id == user_id)
    if with_relations:
        stmt = stmt.options(
            selectinload(User.profile),
            selectinload(User.emergency_contacts),
            selectinload(User.documents),
        )
    else:
        stmt = stmt.options(selectinload(User.profile))
    stmt = _scope_filter(stmt, current_admin)

    user = (await db.execute(stmt)).scalar_one_or_none()
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    return user


@router.get("/{user_id}", response_model=AdminUserDetailResponse)
async def get_user_detail(
    user_id: uuid.UUID,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Return single user detail including medical profile, contacts, and documents."""
    user = await _fetch_user_or_404(db, user_id, current_admin, with_relations=True)

    profile = getattr(user, "profile", None)
    profile_summary = (
        AdminProfileSummary(
            id=profile.id,
            full_name=profile.full_name,
            blood_group=profile.blood_group,
            qr_uid=profile.qr_uid,
            qr_is_active=bool(getattr(profile, "qr_is_active", True)),
            allergies=list(profile.allergies or []),
            chronic_conditions=list(profile.chronic_conditions or []),
            wizard_completed=bool(getattr(profile, "wizard_completed", False)),
        )
        if profile
        else None
    )

    contacts = [
        AdminContactSummary(
            id=c.id,
            name=c.name,
            relation=c.relation,
            phone=c.phone,
            notify_on_scan=bool(getattr(c, "notify_on_scan", True)),
        )
        for c in (getattr(user, "emergency_contacts", None) or [])
    ]

    documents = [
        AdminDocumentSummary(
            id=d.id,
            file_name=d.file_name,
            file_type=d.file_type,
            mime_type=d.mime_type,
            file_size_bytes=int(d.file_size_bytes),
            uploaded_at=d.uploaded_at,
        )
        for d in (getattr(user, "documents", None) or [])
    ]

    return AdminUserDetailResponse(
        id=user.id,
        email=user.email,
        phone=user.phone,
        role=(getattr(user, "role", "user") or "user").upper(),
        is_active=getattr(user, "is_active", True) is not False,
        deleted_at=getattr(user, "deleted_at", None),
        consent_given=bool(getattr(user, "consent_given", False)),
        consent_timestamp=getattr(user, "consent_timestamp", None),
        tenant_id=getattr(user, "tenant_id", None),
        created_at=user.created_at,
        profile=profile_summary,
        emergency_contacts=contacts,
        documents=documents,
    )


@router.patch("/{user_id}", response_model=AdminUserListItem)
async def update_user(
    user_id: uuid.UUID,
    payload: AdminUserUpdateRequest,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Update a user's role and/or active status."""
    user = await _fetch_user_or_404(db, user_id, current_admin)

    if getattr(user, "deleted_at", None) is not None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot modify a soft-deleted user",
        )

    admin_role = (getattr(current_admin, "role", "user") or "user").upper()

    if payload.role is not None:
        new_role = payload.role.strip().upper()
        if new_role not in VALID_USER_ROLES:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=f"Invalid role '{new_role}'",
            )
        if new_role == "SUPER_ADMIN" and admin_role != "SUPER_ADMIN":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only SUPER_ADMIN may grant SUPER_ADMIN privileges",
            )
        user.role = new_role if new_role != "USER" else "user"

    if payload.is_active is not None:
        user.is_active = payload.is_active
        if not payload.is_active:
            user.refresh_token_hash = None

    db.add(user)
    await audit_service.record_admin_action(
        db,
        current_admin,
        action="user.update",
        resource="user",
        resource_id=str(user.id),
        details={"role": payload.role, "is_active": payload.is_active},
        request=request,
    )
    await db.commit()
    return _to_list_item(user)


@router.delete("/{user_id}", response_model=AdminUserDeleteResponse)
async def soft_delete_user(
    user_id: uuid.UUID,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Soft-delete a user for DPDPA 2023 compliance without breaking foreign-key audit trails."""
    user = await _fetch_user_or_404(db, user_id, current_admin)
    if str(user.id) == str(current_admin.id):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Admins cannot delete their own account",
        )

    now = datetime.now(timezone.utc)
    user.is_active = False
    user.deleted_at = now
    user.refresh_token_hash = None
    db.add(user)
    await audit_service.record_admin_action(
        db,
        current_admin,
        action="user.soft_delete",
        resource="user",
        resource_id=str(user.id),
        details={"deleted_at": now.isoformat()},
        request=request,
    )
    await db.commit()

    return AdminUserDeleteResponse(
        status="soft_deleted",
        user_id=user.id,
        deleted_at=now,
    )
