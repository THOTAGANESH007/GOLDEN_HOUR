"""
Super-Admin Tenant Management endpoints (Phase 6):
- GET   /api/v1/admin/tenants
- POST  /api/v1/admin/tenants
- GET   /api/v1/admin/tenants/{tenant_id}
- PATCH /api/v1/admin/tenants/{tenant_id}
"""
from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.tenant import Tenant
from app.models.user import User
from app.services import audit_service
from app.schemas.tenant import (
    TenantAdminSummary,
    TenantCreate,
    TenantListResponse,
    TenantResponse,
    TenantUpdate,
)

router = APIRouter(prefix="/admin/tenants", tags=["Super-Admin Tenants"])


async def require_super_admin(
    current_user: User = Depends(get_current_user),
) -> User:
    role = (getattr(current_user, "role", "user") or "user").upper()
    if role != "SUPER_ADMIN":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="SUPER_ADMIN privileges required to manage tenants",
        )
    return current_user


async def _build_tenant_response(db: AsyncSession, tenant: Tenant) -> TenantResponse:
    count_res = await db.execute(
        select(func.count(User.id))
        .where(User.tenant_id == tenant.id)
        .execution_options(bypass_tenant_filter=True)
    )
    user_count = int(count_res.scalar() or 0)

    admins_res = await db.execute(
        select(User)
        .where(
            User.tenant_id == tenant.id,
            User.role.in_(("admin", "ADMIN", "tenant_admin", "TENANT_ADMIN", "super_admin", "SUPER_ADMIN")),
        )
        .execution_options(bypass_tenant_filter=True)
    )
    admins = [
        TenantAdminSummary(
            id=u.id,
            phone=u.phone,
            email=u.email,
            role=u.role,
        )
        for u in admins_res.scalars().all()
    ]

    return TenantResponse(
        id=tenant.id,
        name=tenant.name,
        domain=tenant.domain,
        status=tenant.status,
        user_count=user_count,
        admins=admins,
        created_at=tenant.created_at,
        updated_at=tenant.updated_at,
    )


async def _assign_admin_if_requested(
    db: AsyncSession,
    tenant: Tenant,
    admin_user_id: uuid.UUID | None,
    admin_email: str | None,
) -> None:
    if admin_user_id is None and not admin_email:
        return

    user: User | None = None
    if admin_user_id is not None:
        res = await db.execute(
            select(User)
            .where(User.id == admin_user_id)
            .execution_options(bypass_tenant_filter=True)
        )
        user = res.scalar_one_or_none()
    elif admin_email:
        normalized_email = admin_email.strip().lower()
        res = await db.execute(
            select(User)
            .where(User.email == normalized_email)
            .execution_options(bypass_tenant_filter=True)
        )
        user = res.scalar_one_or_none()
        if user is None:
            user = User(
                id=uuid.uuid4(),
                email=normalized_email,
                role="admin",
                tenant_id=tenant.id,
                consent_given=True,
                consent_timestamp=datetime.now(timezone.utc),
            )
            db.add(user)
            return

    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Specified admin user not found",
        )

    user.tenant_id = tenant.id
    if (user.role or "user").upper() not in ("SUPER_ADMIN",):
        user.role = "admin"
    db.add(user)


@router.get("", response_model=TenantListResponse)
async def list_tenants(
    super_admin: User = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
):
    """List all enterprise tenants with user counts and assigned admins."""
    res = await db.execute(
        select(Tenant)
        .order_by(Tenant.created_at.desc())
        .execution_options(bypass_tenant_filter=True)
    )
    tenants = list(res.scalars().all())
    items = [await _build_tenant_response(db, t) for t in tenants]
    return TenantListResponse(items=items, total=len(items))


@router.post("", response_model=TenantResponse, status_code=status.HTTP_201_CREATED)
async def create_tenant(
    payload: TenantCreate,
    request: Request,
    super_admin: User = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
):
    """Create a new enterprise tenant and optionally bind an initial admin user."""
    normalized_domain = payload.domain.strip().lower()
    existing_res = await db.execute(
        select(Tenant)
        .where(Tenant.domain == normalized_domain)
        .execution_options(bypass_tenant_filter=True)
    )
    if existing_res.scalar_one_or_none() is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Tenant domain '{normalized_domain}' already exists",
        )

    now = datetime.now(timezone.utc)
    tenant = Tenant(
        id=uuid.uuid4(),
        name=payload.name.strip(),
        domain=normalized_domain,
        status=payload.status,
        created_at=now,
        updated_at=now,
    )
    db.add(tenant)
    await db.flush()

    await _assign_admin_if_requested(
        db, tenant, payload.admin_user_id, payload.admin_email
    )
    await audit_service.record_admin_action(
        db,
        super_admin,
        action="tenant.create",
        resource="tenant",
        resource_id=str(tenant.id),
        details={"name": tenant.name, "domain": tenant.domain},
        request=request,
    )
    await db.commit()
    return await _build_tenant_response(db, tenant)


@router.get("/{tenant_id}", response_model=TenantResponse)
async def get_tenant(
    tenant_id: uuid.UUID,
    super_admin: User = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
):
    """Get tenant configuration details and assigned admins."""
    res = await db.execute(
        select(Tenant)
        .where(Tenant.id == tenant_id)
        .execution_options(bypass_tenant_filter=True)
    )
    tenant = res.scalar_one_or_none()
    if tenant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Tenant not found"
        )
    return await _build_tenant_response(db, tenant)


@router.patch("/{tenant_id}", response_model=TenantResponse)
async def update_tenant(
    tenant_id: uuid.UUID,
    payload: TenantUpdate,
    request: Request,
    super_admin: User = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
):
    """Update tenant name, domain, status, or assign an admin user."""
    res = await db.execute(
        select(Tenant)
        .where(Tenant.id == tenant_id)
        .execution_options(bypass_tenant_filter=True)
    )
    tenant = res.scalar_one_or_none()
    if tenant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Tenant not found"
        )

    if payload.name is not None:
        tenant.name = payload.name.strip()
    if payload.domain is not None:
        normalized_domain = payload.domain.strip().lower()
        if normalized_domain != tenant.domain:
            dup_res = await db.execute(
                select(Tenant)
                .where(Tenant.domain == normalized_domain)
                .execution_options(bypass_tenant_filter=True)
            )
            if dup_res.scalar_one_or_none() is not None:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail=f"Tenant domain '{normalized_domain}' already exists",
                )
        tenant.domain = normalized_domain
    if payload.status is not None:
        tenant.status = payload.status

    tenant.updated_at = datetime.now(timezone.utc)
    db.add(tenant)

    await _assign_admin_if_requested(
        db, tenant, payload.admin_user_id, payload.admin_email
    )
    await audit_service.record_admin_action(
        db,
        super_admin,
        action="tenant.update",
        resource="tenant",
        resource_id=str(tenant.id),
        details={"name": tenant.name, "status": tenant.status},
        request=request,
    )
    await db.commit()
    return await _build_tenant_response(db, tenant)

