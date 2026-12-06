"""
Admin System Settings & Feature Flags endpoints (Admin Panel Phase 7):
- GET /api/v1/admin/settings
- PUT /api/v1/admin/settings/{key}
Strictly restricted to SUPER_ADMIN; never returns secret/credential keys.
"""
from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.admin_audit import AdminAuditLog
from app.models.system_setting import SystemSetting
from app.models.user import User
from app.schemas.admin_settings import (
    SystemSettingItem,
    SystemSettingListResponse,
    SystemSettingUpdateRequest,
)
from app.services.feature_flags import DEFAULT_FLAG_VALUES, parse_typed_value

router = APIRouter(prefix="/admin/settings", tags=["Admin Settings"])

_SECRET_SUBSTRINGS = ("SECRET", "PASSWORD", "TOKEN", "PRIVATE_KEY", "API_KEY", "DSN")


def _is_safe_setting_key(key: str) -> bool:
    upper = key.upper()
    return not any(tok in upper for tok in _SECRET_SUBSTRINGS)


def _normalize_storage_value(raw: str | bool | int, value_type: str) -> str:
    if value_type == "bool":
        if isinstance(raw, bool):
            return "true" if raw else "false"
        parsed = parse_typed_value(str(raw), "bool")
        return "true" if parsed else "false"
    if value_type == "int":
        parsed_int = parse_typed_value(str(raw), "int")
        return str(parsed_int)
    return str(raw)


def _to_item(row: SystemSetting) -> SystemSettingItem:
    return SystemSettingItem(
        id=row.id,
        key=row.key,
        value=row.value,
        value_type=row.value_type,
        description=row.description,
        updated_at=row.updated_at,
    )


@router.get("", response_model=SystemSettingListResponse)
async def list_settings(
    _current_admin: User = Depends(require_admin_role("SUPER_ADMIN")),
    db: AsyncSession = Depends(get_db),
):
    """List all non-secret system settings and feature flags (SUPER_ADMIN only)."""
    rows = (
        await db.execute(select(SystemSetting).order_by(SystemSetting.key.asc()))
    ).scalars().all()
    safe_rows = [r for r in rows if _is_safe_setting_key(r.key)]
    return SystemSettingListResponse(items=[_to_item(r) for r in safe_rows])


@router.put("/{setting_key}", response_model=SystemSettingItem)
async def update_setting(
    setting_key: str,
    payload: SystemSettingUpdateRequest,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN")),
    db: AsyncSession = Depends(get_db),
):
    """Update (or initialize) a configurable setting cleanly (SUPER_ADMIN only)."""
    normalized_key = setting_key.strip().upper()
    if not normalized_key or not _is_safe_setting_key(normalized_key):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or restricted setting key",
        )

    res = await db.execute(
        select(SystemSetting).where(SystemSetting.key == normalized_key)
    )
    row = res.scalar_one_or_none()

    if row is None:
        inferred_type = (
            payload.value_type
            or DEFAULT_FLAG_VALUES.get(normalized_key, ("", "string"))[1]
        )
        try:
            stored_val = _normalize_storage_value(payload.value, inferred_type)
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=str(exc),
            )
        row = SystemSetting(
            id=uuid.uuid4(),
            key=normalized_key,
            value=stored_val,
            value_type=inferred_type,
            description=payload.description,
            updated_by=current_admin.id,
            updated_at=datetime.now(timezone.utc),
        )
    else:
        target_type = payload.value_type or row.value_type
        try:
            stored_val = _normalize_storage_value(payload.value, target_type)
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=str(exc),
            )
        row.value = stored_val
        if payload.value_type is not None:
            row.value_type = payload.value_type
        if payload.description is not None:
            row.description = payload.description
        row.updated_by = current_admin.id
        row.updated_at = datetime.now(timezone.utc)

    db.add(row)
    db.add(
        AdminAuditLog(
            id=uuid.uuid4(),
            admin_id=current_admin.id,
            admin_email=getattr(current_admin, "email", None),
            action="setting.update",
            resource_type="system_setting",
            resource_id=normalized_key,
            details={"key": normalized_key, "value": row.value, "type": row.value_type},
            ip_address=request.client.host if request.client else None,
            user_agent=request.headers.get("user-agent"),
            created_at=datetime.now(timezone.utc),
        )
    )
    await db.commit()
    return _to_item(row)
