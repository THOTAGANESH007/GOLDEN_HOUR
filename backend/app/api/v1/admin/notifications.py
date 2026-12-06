"""
Admin Notification Engine endpoints (Admin Panel Phase 5):
- POST /api/v1/admin/notifications/push
- GET  /api/v1/admin/notifications/history
- GET  /api/v1/admin/notifications/{notification_id}
Integrates with notification_service.send_enhanced_push, logs to admin_audit,
and enforces max 100 notifications per hour per admin.
"""
from collections import defaultdict, deque
from datetime import datetime, timedelta, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.admin_audit import AdminAuditLog
from app.models.admin_notification_log import AdminNotificationLog
from app.models.in_app_notification import InAppNotification
from app.models.user import User
from app.schemas.admin_notifications import (
    AdminNotificationHistoryResponse,
    AdminNotificationLogItem,
    AdminPushRequest,
)
from app.services.notification_service import send_enhanced_push

router = APIRouter(prefix="/admin/notifications", tags=["Admin Notifications"])

MAX_NOTIFICATIONS_PER_HOUR = 100
_RATE_WINDOW = timedelta(hours=1)
_admin_dispatch_timestamps: dict[str, deque[datetime]] = defaultdict(deque)


def reset_admin_notification_rate_limit() -> None:
    """Clear in-memory rate-limit counters (intended for unit tests)."""
    _admin_dispatch_timestamps.clear()


def enforce_admin_notification_rate_limit(
    admin_id: uuid.UUID,
    count: int = 1,
    *,
    now: datetime | None = None,
) -> None:
    """Enforce max 100 notification sends per hour per admin."""
    ts = now or datetime.now(timezone.utc)
    cutoff = ts - _RATE_WINDOW
    key = str(admin_id)
    bucket = _admin_dispatch_timestamps[key]

    while bucket and bucket[0] < cutoff:
        bucket.popleft()

    if len(bucket) + max(1, count) > MAX_NOTIFICATIONS_PER_HOUR:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail=(
                f"Admin notification rate limit exceeded "
                f"(max {MAX_NOTIFICATIONS_PER_HOUR} per hour)"
            ),
        )

    for _ in range(max(1, count)):
        bucket.append(ts)


def _to_log_item(row: AdminNotificationLog) -> AdminNotificationLogItem:
    return AdminNotificationLogItem(
        id=row.id,
        admin_id=row.admin_id,
        tenant_id=row.tenant_id,
        title=row.title,
        body=row.body,
        category=row.category,
        recipient_user_ids=list(row.recipient_user_ids or []),
        broadcast_all=bool(row.broadcast_all),
        target_count=int(row.target_count or 0),
        sent_count=int(row.sent_count or 0),
        failed_count=int(row.failed_count or 0),
        delivery_status=row.delivery_status,
        created_at=row.created_at,
    )


@router.post("/push", response_model=AdminNotificationLogItem, status_code=status.HTTP_201_CREATED)
async def push_admin_notification(
    payload: AdminPushRequest,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Dispatch FCM push + in-app notifications, write delivery log & admin_audit record."""
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)

    user_stmt = select(User).where(User.deleted_at.is_(None), User.is_active.is_(True))
    if not payload.broadcast_all:
        user_stmt = user_stmt.where(User.id.in_(payload.target_user_ids))
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        user_stmt = user_stmt.where(User.tenant_id == admin_tenant)
    user_stmt = user_stmt.execution_options(bypass_tenant_filter=True)

    recipients = (await db.execute(user_stmt)).scalars().all()
    if not recipients and not payload.broadcast_all:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active target users found",
        )

    dispatch_units = max(1, len(recipients))
    enforce_admin_notification_rate_limit(current_admin.id, count=dispatch_units)

    fcm_tokens = [u.fcm_token for u in recipients if getattr(u, "fcm_token", None)]
    sent_count = 0
    failed_count = 0
    if fcm_tokens:
        sent_count, failed_count = await send_enhanced_push(
            fcm_tokens=fcm_tokens,
            title=payload.title.strip(),
            body=payload.body.strip(),
            category=payload.category,
            custom_data={"source": "admin_panel"},
        )

    for u in recipients:
        db.add(
            InAppNotification(
                id=uuid.uuid4(),
                tenant_id=getattr(u, "tenant_id", None),
                user_id=u.id,
                type=payload.category,
                title=payload.title.strip(),
                body=payload.body.strip(),
                data={"source": "admin_panel", "category": payload.category},
                read=False,
            )
        )

    if failed_count == 0:
        delivery_status = "sent"
    elif sent_count > 0:
        delivery_status = "partial"
    else:
        delivery_status = "failed"

    log_id = uuid.uuid4()
    now = datetime.now(timezone.utc)
    notif_log = AdminNotificationLog(
        id=log_id,
        admin_id=current_admin.id,
        tenant_id=admin_tenant,
        title=payload.title.strip(),
        body=payload.body.strip(),
        category=payload.category,
        recipient_user_ids=[str(u.id) for u in recipients],
        broadcast_all=payload.broadcast_all,
        target_count=len(recipients),
        sent_count=sent_count,
        failed_count=failed_count,
        delivery_status=delivery_status,
        created_at=now,
    )
    db.add(notif_log)

    audit_entry = AdminAuditLog(
        id=uuid.uuid4(),
        admin_id=current_admin.id,
        admin_email=getattr(current_admin, "email", None),
        action="notification.push",
        resource_type="admin_notification",
        resource_id=str(log_id),
        details={
            "title": payload.title.strip(),
            "category": payload.category,
            "target_count": len(recipients),
            "sent_count": sent_count,
            "failed_count": failed_count,
            "delivery_status": delivery_status,
            "broadcast_all": payload.broadcast_all,
        },
        ip_address=request.client.host if request.client else None,
        user_agent=request.headers.get("user-agent"),
        created_at=now,
    )
    db.add(audit_entry)
    await db.commit()

    return _to_log_item(notif_log)


@router.get("/history", response_model=AdminNotificationHistoryResponse)
async def get_notification_history(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return paginated history of admin-dispatched notifications."""
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)

    filters = []
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        filters.append(AdminNotificationLog.tenant_id == admin_tenant)

    count_stmt = (
        select(func.count(AdminNotificationLog.id))
        .where(*filters)
        .execution_options(bypass_tenant_filter=True)
    )
    total = int((await db.execute(count_stmt)).scalar() or 0)

    list_stmt = (
        select(AdminNotificationLog)
        .where(*filters)
        .order_by(AdminNotificationLog.created_at.desc())
        .offset((page - 1) * page_size)
        .limit(page_size)
        .execution_options(bypass_tenant_filter=True)
    )
    rows = (await db.execute(list_stmt)).scalars().all()

    return AdminNotificationHistoryResponse(
        items=[_to_log_item(r) for r in rows],
        total=total,
        page=page,
        page_size=page_size,
    )


@router.get("/{notification_id}", response_model=AdminNotificationLogItem)
async def get_notification_detail(
    notification_id: uuid.UUID,
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Fetch a single admin notification log record."""
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)

    stmt = select(AdminNotificationLog).where(AdminNotificationLog.id == notification_id)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        stmt = stmt.where(AdminNotificationLog.tenant_id == admin_tenant)
    stmt = stmt.execution_options(bypass_tenant_filter=True)

    row = (await db.execute(stmt)).scalar_one_or_none()
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Notification record not found",
        )
    return _to_log_item(row)
