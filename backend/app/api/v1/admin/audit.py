"""
Admin Audit Log endpoints (Admin Panel Phase 8 — immutable read-only + CSV export):
- GET /api/v1/admin/audit
- GET /api/v1/admin/audit/export?format=csv
"""
import csv
from datetime import date, datetime, time, timezone
from io import StringIO
import json
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import Response
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.admin_audit import AdminAuditLog
from app.models.user import User
from app.schemas.admin_audit import AdminAuditItem, AdminAuditListResponse

router = APIRouter(prefix="/admin/audit", tags=["Admin Audit Log"])


def _build_audit_filters(
    *,
    start_date: date | None,
    end_date: date | None,
    action: str | None,
    admin_user_id: uuid.UUID | None,
    user_query: str | None,
) -> list:
    filters = []
    if start_date is not None:
        filters.append(
            AdminAuditLog.created_at
            >= datetime.combine(start_date, time.min, tzinfo=timezone.utc)
        )
    if end_date is not None:
        filters.append(
            AdminAuditLog.created_at
            <= datetime.combine(end_date, time.max, tzinfo=timezone.utc)
        )
    if action and action.strip():
        filters.append(AdminAuditLog.action == action.strip())
    if admin_user_id is not None:
        filters.append(AdminAuditLog.admin_id == admin_user_id)
    if user_query and user_query.strip():
        filters.append(AdminAuditLog.admin_email.ilike(f"%{user_query.strip()}%"))
    return filters


def _to_item(row: AdminAuditLog) -> AdminAuditItem:
    return AdminAuditItem(
        id=row.id,
        admin_id=row.admin_id,
        admin_email=row.admin_email,
        action=row.action,
        resource_type=row.resource_type,
        resource_id=row.resource_id,
        details=dict(row.details or {}),
        ip_address=row.ip_address,
        user_agent=row.user_agent,
        created_at=row.created_at,
    )


@router.get("/export")
async def export_audit_logs_csv(
    format: str = Query("csv"),
    start_date: date | None = Query(None),
    end_date: date | None = Query(None),
    action: str | None = Query(None, max_length=120),
    admin_user_id: uuid.UUID | None = Query(None),
    user: str | None = Query(None, max_length=120),
    _current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Export filtered audit logs as downloadable CSV (immutable read-only)."""
    if format.strip().lower() != "csv":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Only format=csv is supported for audit exports",
        )

    filters = _build_audit_filters(
        start_date=start_date,
        end_date=end_date,
        action=action,
        admin_user_id=admin_user_id,
        user_query=user,
    )
    stmt = (
        select(AdminAuditLog)
        .where(*filters)
        .order_by(AdminAuditLog.created_at.desc())
        .limit(5000)
    )
    rows = (await db.execute(stmt)).scalars().all()

    buf = StringIO()
    fieldnames = [
        "id",
        "admin_user_id",
        "admin_email",
        "action",
        "resource_type",
        "resource_id",
        "ip_address",
        "details",
        "timestamp",
    ]
    writer = csv.DictWriter(buf, fieldnames=fieldnames)
    writer.writeheader()
    for row in rows:
        writer.writerow(
            {
                "id": str(row.id),
                "admin_user_id": str(row.admin_id) if row.admin_id else "",
                "admin_email": row.admin_email or "",
                "action": row.action,
                "resource_type": row.resource_type,
                "resource_id": row.resource_id or "",
                "ip_address": row.ip_address or "",
                "details": json.dumps(row.details or {}, sort_keys=True),
                "timestamp": row.created_at.isoformat(),
            }
        )

    return Response(
        content=buf.getvalue(),
        media_type="text/csv; charset=utf-8",
        headers={
            "Content-Disposition": 'attachment; filename="golden_hour_audit_log.csv"'
        },
    )


@router.get("", response_model=AdminAuditListResponse)
async def list_audit_logs(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    start_date: date | None = Query(None),
    end_date: date | None = Query(None),
    action: str | None = Query(None, max_length=120),
    admin_user_id: uuid.UUID | None = Query(None),
    user: str | None = Query(None, max_length=120),
    _current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return paginated immutable audit log entries filterable by date, action, and user."""
    filters = _build_audit_filters(
        start_date=start_date,
        end_date=end_date,
        action=action,
        admin_user_id=admin_user_id,
        user_query=user,
    )

    total = int(
        (await db.execute(select(func.count(AdminAuditLog.id)).where(*filters))).scalar()
        or 0
    )
    rows = (
        await db.execute(
            select(AdminAuditLog)
            .where(*filters)
            .order_by(AdminAuditLog.created_at.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        )
    ).scalars().all()

    return AdminAuditListResponse(
        items=[_to_item(r) for r in rows],
        total=total,
        page=page,
        page_size=page_size,
    )
