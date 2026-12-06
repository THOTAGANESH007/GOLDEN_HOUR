"""
Notification endpoints: history, false alarm, test send.
"""
import logging
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.in_app_notification import InAppNotification
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.schemas.notification import (
    CATEGORY_EMERGENCY_SOS,
    INBOX_TYPE_MEDICATION_REMINDER,
    INBOX_TYPE_PROFILE_NUDGE,
    INBOX_TYPE_SCAN_EVENT,
    INBOX_TYPE_SOS_ALERT,
    INBOX_TYPE_SYSTEM_UPDATE,
    VALID_CATEGORIES,
    InAppNotificationInboxResponse,
    InAppNotificationResponse,
    PushNotificationRequest,
    PushNotificationResponse,
)
from app.schemas.scan_event import ScanEventListResponse
from app.services.notification_service import send_enhanced_push

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/notifications", tags=["Notifications"])


_PUSH_TO_INBOX_TYPE = {
    "emergency_sos": INBOX_TYPE_SOS_ALERT,
    "sos_alert": INBOX_TYPE_SOS_ALERT,
    "radar_alert": INBOX_TYPE_SCAN_EVENT,
    "scan_event": INBOX_TYPE_SCAN_EVENT,
    "medication_reminder": INBOX_TYPE_MEDICATION_REMINDER,
    "safety_tip": INBOX_TYPE_PROFILE_NUDGE,
    "profile_nudge": INBOX_TYPE_PROFILE_NUDGE,
    "app_update": INBOX_TYPE_SYSTEM_UPDATE,
    "system_update": INBOX_TYPE_SYSTEM_UPDATE,
}


def map_push_category_to_inbox_type(category: str) -> str:
    return _PUSH_TO_INBOX_TYPE.get(category, INBOX_TYPE_SYSTEM_UPDATE)


async def create_in_app_notification(
    db: AsyncSession,
    user_id: uuid.UUID,
    *,
    notif_type: str,
    title: str,
    body: str,
    data: dict | None = None,
    tenant_id: uuid.UUID | None = None,
) -> InAppNotification:
    item = InAppNotification(
        id=uuid.uuid4(),
        tenant_id=tenant_id,
        user_id=user_id,
        type=notif_type,
        title=title,
        body=body,
        data=dict(data or {}),
        read=False,
        created_at=datetime.now(timezone.utc),
    )
    db.add(item)
    return item


@router.get("/inbox", response_model=InAppNotificationInboxResponse)
async def list_in_app_notifications(
    page: int = 1,
    page_size: int = 20,
    unread_only: bool = False,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    stmt = (
        select(InAppNotification)
        .where(InAppNotification.user_id == current_user.id)
        .order_by(InAppNotification.created_at.desc())
    )
    res = await db.execute(stmt)
    all_items = list(res.scalars().all())
    all_items.sort(key=lambda n: n.created_at, reverse=True)

    unread_count = sum(1 for item in all_items if not item.read)
    filtered = [item for item in all_items if not item.read] if unread_only else all_items

    total = len(filtered)
    offset = max(0, (page - 1) * page_size)
    paged = filtered[offset : offset + page_size]

    return InAppNotificationInboxResponse(
        items=[InAppNotificationResponse.model_validate(item) for item in paged],
        total=total,
        unread_count=unread_count,
        page=page,
        page_size=page_size,
        has_more=(offset + len(paged)) < total,
    )


@router.patch("/inbox/{notification_id}/read", response_model=InAppNotificationResponse)
async def mark_inbox_notification_read(
    notification_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(InAppNotification).where(
            InAppNotification.id == notification_id,
            InAppNotification.user_id == current_user.id,
        )
    )
    item = res.scalar_one_or_none()
    if not item:
        raise HTTPException(status_code=404, detail="Notification not found")

    item.read = True
    db.add(item)
    await db.commit()
    return InAppNotificationResponse.model_validate(item)


@router.post("/inbox/read-all", status_code=status.HTTP_200_OK)
async def mark_all_inbox_notifications_read(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    await db.execute(
        update(InAppNotification)
        .where(
            InAppNotification.user_id == current_user.id,
            InAppNotification.read == False,  # noqa: E712
        )
        .values(read=True)
    )
    await db.commit()
    return {"status": "ok", "message": "All notifications marked as read"}


@router.get("/history", response_model=ScanEventListResponse)
async def get_notification_history(
    page: int = 1,
    page_size: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Paginated scan + notification history for the patient."""
    offset = (page - 1) * page_size

    count_result = await db.execute(
        select(ScanEvent).where(ScanEvent.user_id == current_user.id)
    )
    total = len(count_result.scalars().all())

    result = await db.execute(
        select(ScanEvent)
        .where(ScanEvent.user_id == current_user.id)
        .order_by(ScanEvent.scanned_at.desc())
        .offset(offset)
        .limit(page_size)
    )
    items = result.scalars().all()

    return ScanEventListResponse(
        items=items, total=total, page=page, page_size=page_size
    )


@router.post("/false-alarm/{scan_id}", status_code=status.HTTP_200_OK)
async def mark_false_alarm(
    scan_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Mark a scan event as a false alarm."""
    result = await db.execute(
        select(ScanEvent).where(
            ScanEvent.id == scan_id, ScanEvent.user_id == current_user.id
        )
    )
    event = result.scalar_one_or_none()
    if not event:
        raise HTTPException(status_code=404, detail="Scan event not found")

    event.is_false_alarm = True
    db.add(event)
    return {"message": "Marked as false alarm"}


@router.post("/test", status_code=status.HTTP_200_OK)
async def send_test_notification(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Send a test SMS and WhatsApp to the patient's own phone number."""
    from datetime import datetime, timezone
    from app.services.notification_service import send_whatsapp

    now = datetime.now(timezone.utc)
    wa_ok = await send_whatsapp(
        phone=current_user.phone,
        patient_name="Test Patient",
        scan_time=now,
        maps_url=None,
        responder_name="Golden Hour Test",
    )

    return {
        "whatsapp_sent": wa_ok,
        "message": "Test notification dispatched",
    }


@router.post("/push", response_model=PushNotificationResponse, status_code=status.HTTP_200_OK)
async def dispatch_push_notification(
    req: PushNotificationRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Dispatch enhanced push notification (SOS, safety tip, app update, or radar alert).
    Supports category targeting, data-only background sync, and analytics logging.
    """
    category = req.category if req.category in VALID_CATEGORIES else CATEGORY_EMERGENCY_SOS
    tokens: list[str] = list(req.fcm_tokens or [])
    inbox_user_ids: list[uuid.UUID] = []

    if req.target_user_ids:
        try:
            target_uuids = [uuid.UUID(uid) for uid in req.target_user_ids]
            inbox_user_ids.extend(target_uuids)
            stmt = select(User.fcm_token).where(
                User.id.in_(target_uuids),
                User.fcm_token.isnot(None),
            )
            res = await db.execute(stmt)
            fetched_tokens = [t for t in res.scalars().all() if t]
            tokens.extend(fetched_tokens)
        except Exception:
            pass
    else:
        inbox_user_ids.append(current_user.id)

    if not tokens:
        if current_user.fcm_token:
            tokens.append(current_user.fcm_token)
        else:
            tokens.append("test_fcm_token_device")

    tokens = list(set(tokens))
    success, failure = await send_enhanced_push(
        fcm_tokens=tokens,
        title=req.title,
        body=req.body,
        category=category,
        custom_data=req.data,
        is_data_only=req.is_data_only,
    )

    inbox_type = map_push_category_to_inbox_type(req.category)
    for uid in inbox_user_ids:
        await create_in_app_notification(
            db,
            uid,
            notif_type=inbox_type,
            title=req.title,
            body=req.body,
            data=req.data,
            tenant_id=getattr(current_user, "tenant_id", None),
        )
    try:
        await db.commit()
    except Exception as exc:
        logger.debug("Skipping commit on non-persistent session: %s", exc)

    now_iso = datetime.now(timezone.utc).isoformat()
    logger.info(
        "analytics_event=notification_sent category=%s recipients=%d success=%d failure=%d is_data_only=%s",
        category,
        len(tokens),
        success,
        failure,
        req.is_data_only,
    )

    return PushNotificationResponse(
        status="success",
        message=f"Push notification dispatched ({success} succeeded, {failure} failed)",
        success_count=success,
        failure_count=failure,
        category=category,
        is_data_only=req.is_data_only,
        analytics_event="notification_sent",
        dispatched_at=now_iso,
    )

