"""
Admin Authentication & RBAC endpoints (Admin Panel Phase 2):
- POST /api/v1/admin/auth/login
- POST /api/v1/admin/auth/refresh
- POST /api/v1/admin/auth/logout
- GET  /api/v1/admin/auth/me
"""
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from jwt import InvalidTokenError as JWTError
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import (
    DEFAULT_ADMIN_ROLE_PERMISSIONS,
    get_current_user,
    require_admin_role,
)
from app.models.admin_role import AdminRole
from app.models.user import User
from app.schemas.admin_auth import (
    AdminAuthTokenResponse,
    AdminLoginRequest,
    AdminLogoutResponse,
    AdminRefreshRequest,
    AdminUserOut,
)
from app.services import audit_service, auth_service

router = APIRouter(prefix="/admin/auth", tags=["Admin Auth"])

ALLOWED_LOGIN_ROLES = frozenset(
    {"SUPER_ADMIN", "MANAGER", "VIEWER", "TENANT_ADMIN", "MODERATOR"}
)


async def _resolve_permissions(db: AsyncSession, role: str) -> list[str]:
    normalized = role.upper()
    try:
        res = await db.execute(select(AdminRole).where(AdminRole.name == normalized))
        role_row = res.scalar_one_or_none()
        if role_row is not None and isinstance(role_row.permissions, list):
            return list(role_row.permissions)
    except Exception:
        pass
    return list(DEFAULT_ADMIN_ROLE_PERMISSIONS.get(normalized, []))


def _build_admin_user_out(user: User, permissions: list[str]) -> AdminUserOut:
    role_upper = (getattr(user, "role", "user") or "user").upper()
    return AdminUserOut(
        id=user.id,
        email=user.email,
        role=role_upper,
        tenant_id=getattr(user, "tenant_id", None),
        permissions=permissions,
    )


@router.post("/login", response_model=AdminAuthTokenResponse)
async def admin_login(
    payload: AdminLoginRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
):
    """Authenticate an admin user with email + password and issue JWT pair."""
    user = await auth_service.get_user_by_email(db, payload.email)
    if user is None or not auth_service.verify_password(
        payload.password, getattr(user, "password_hash", None)
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )

    role_upper = (getattr(user, "role", "user") or "user").upper()
    if getattr(user, "is_active", True) is False or getattr(user, "deleted_at", None) is not None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin account is deactivated",
        )
    if role_upper not in ALLOWED_LOGIN_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin portal access requires an admin role",
        )

    access_token = auth_service.create_access_token(
        user_id=user.id,
        tenant_id=getattr(user, "tenant_id", None),
        email=user.email,
        role=role_upper,
    )
    refresh_token = auth_service.create_refresh_token(user.id)
    await auth_service.store_refresh_token(db, user, refresh_token)
    await audit_service.record_admin_action(
        db,
        user,
        action="auth.login",
        resource="admin_auth",
        details={"role": role_upper},
        resource_id=str(user.id),
        request=request,
    )
    await db.commit()

    permissions = await _resolve_permissions(db, role_upper)
    return AdminAuthTokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        user=_build_admin_user_out(user, permissions),
    )


@router.post("/refresh", response_model=AdminAuthTokenResponse)
async def admin_refresh(
    payload: AdminRefreshRequest,
    db: AsyncSession = Depends(get_db),
):
    """Rotate refresh token and issue a fresh access + refresh JWT pair."""
    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid, expired, or revoked refresh token",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        decoded = auth_service.decode_token(payload.refresh_token)
        if decoded.get("type") != "refresh":
            raise unauthorized
        sub = decoded.get("sub")
        if not sub:
            raise unauthorized
        user_id = uuid.UUID(str(sub))
    except (JWTError, ValueError):
        raise unauthorized

    user = await auth_service.get_user_by_id(db, user_id)
    if user is None or not getattr(user, "refresh_token_hash", None):
        raise unauthorized

    expected_hash = auth_service.hash_token(payload.refresh_token)
    if user.refresh_token_hash != expected_hash:
        raise unauthorized

    role_upper = (getattr(user, "role", "user") or "user").upper()
    if getattr(user, "is_active", True) is False or getattr(user, "deleted_at", None) is not None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin account is deactivated",
        )
    if role_upper not in ALLOWED_LOGIN_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin privileges revoked",
        )

    new_access_token = auth_service.create_access_token(
        user_id=user.id,
        tenant_id=getattr(user, "tenant_id", None),
        email=user.email,
        role=role_upper,
    )
    new_refresh_token = auth_service.create_refresh_token(user.id)
    await auth_service.store_refresh_token(db, user, new_refresh_token)
    await db.commit()

    permissions = await _resolve_permissions(db, role_upper)
    return AdminAuthTokenResponse(
        access_token=new_access_token,
        refresh_token=new_refresh_token,
        user=_build_admin_user_out(user, permissions),
    )


@router.post("/logout", response_model=AdminLogoutResponse)
async def admin_logout(
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Revoke server-side refresh token for the authenticated admin user."""
    await auth_service.revoke_refresh_token(db, current_user)
    await audit_service.record_admin_action(
        db,
        current_user,
        action="auth.logout",
        resource="admin_auth",
        resource_id=str(current_user.id),
        request=request,
    )
    await db.commit()
    return AdminLogoutResponse(status="logged_out")


@router.get("/me", response_model=AdminUserOut)
async def admin_me(
    current_user: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER", "TENANT_ADMIN", "MODERATOR")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return currently authenticated admin user's role and permissions."""
    role_upper = (getattr(current_user, "role", "user") or "user").upper()
    permissions = await _resolve_permissions(db, role_upper)
    return _build_admin_user_out(current_user, permissions)
