"""
Wearable Integration endpoints (Phase 1):
- POST /api/v1/wearable/register
- GET /api/v1/wearable/devices
- DELETE /api/v1/wearable/{device_id}
- POST /api/v1/wearable/sos
- GET /api/v1/wearable/profile-summary
"""
import logging
import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.emergency_contact import EmergencyContact
from app.models.user import User
from app.models.wearable_device import WearableDevice
from app.schemas.wearable import (
    WearableDeviceResponse,
    WearableProfileSummaryResponse,
    WearableRegisterRequest,
    WearableSosRequest,
    WearableSosResponse,
)
from app.services import qr_service
from app.services.notification_service import send_wearable_data_push
from app.services.qr_service import get_or_create_profile

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/wearable", tags=["Wearable Integration"])


@router.post(
    "/register",
    response_model=WearableDeviceResponse,
    status_code=status.HTTP_201_CREATED,
)
async def register_wearable(
    payload: WearableRegisterRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Register or update a Wear OS / watchOS companion device token linked to the user."""
    token = payload.token.strip()
    result = await db.execute(
        select(WearableDevice).where(WearableDevice.token == token)
    )
    device = result.scalar_one_or_none()
    now = datetime.now(timezone.utc)

    if device is not None:
        device.user_id = current_user.id
        device.platform = payload.platform
        device.device_name = payload.device_name or device.device_name
        device.is_active = True
        device.last_seen_at = now
    else:
        device = WearableDevice(
            user_id=current_user.id,
            token=token,
            platform=payload.platform,
            device_name=payload.device_name,
            is_active=True,
            registered_at=now,
            last_seen_at=now,
        )
        db.add(device)

    await db.commit()
    await db.refresh(device)
    return device


@router.get("/devices", response_model=list[WearableDeviceResponse])
async def list_wearables(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """List all paired wearable devices for the authenticated user."""
    result = await db.execute(
        select(WearableDevice)
        .where(WearableDevice.user_id == current_user.id)
        .order_by(WearableDevice.registered_at.desc())
    )
    return result.scalars().all()


@router.delete("/{device_id}", status_code=status.HTTP_200_OK)
async def unregister_wearable(
    device_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Remove a registered wearable device owned by the user."""
    result = await db.execute(
        select(WearableDevice).where(
            WearableDevice.id == device_id,
            WearableDevice.user_id == current_user.id,
        )
    )
    device = result.scalar_one_or_none()
    if not device:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Wearable device not found",
        )

    await db.delete(device)
    await db.commit()
    return {"status": "deleted", "device_id": str(device_id)}


@router.get("/profile-summary", response_model=WearableProfileSummaryResponse)
async def get_wearable_profile_summary(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Minimal emergency medical safety summary formatted for watch screens.
    Respects user privacy toggles and omits large/unnecessary fields.
    """
    profile = await get_or_create_profile(db, current_user)
    contacts_result = await db.execute(
        select(EmergencyContact)
        .where(EmergencyContact.user_id == current_user.id)
        .order_by(EmergencyContact.sort_order)
    )
    contacts = contacts_result.scalars().all()
    primary = contacts[0] if contacts else None

    qr_uid = profile.qr_uid or ""
    return WearableProfileSummaryResponse(
        qr_uid=qr_uid,
        qr_url=f"{settings.app_base_url}/p/{qr_uid}",
        qr_is_active=bool(profile.qr_is_active),
        full_name=profile.full_name if profile.show_name else None,
        blood_group=profile.blood_group,
        allergies=(profile.allergies or [])[:5],
        primary_contact_name=primary.name if primary else None,
        primary_contact_phone=primary.phone if primary else None,
    )


@router.post("/sos", response_model=WearableSosResponse, status_code=status.HTTP_201_CREATED)
async def trigger_wearable_sos(
    payload: WearableSosRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Trigger an emergency SOS from a paired watch.
    Logs a ScanEvent and dispatches the same multi-channel notification pipeline as a QR scan.
    """
    profile = await get_or_create_profile(db, current_user)
    qr_uid = profile.qr_uid or ""

    if payload.device_id is not None:
        dev_result = await db.execute(
            select(WearableDevice).where(
                WearableDevice.id == payload.device_id,
                WearableDevice.user_id == current_user.id,
            )
        )
        device = dev_result.scalar_one_or_none()
        if device is not None:
            device.last_seen_at = datetime.now(timezone.utc)
            db.add(device)

    scan_event = await qr_service.log_scan_event(
        db=db,
        user_id=current_user.id,
        qr_uid=qr_uid,
        responder_name=f"Wearable SOS ({payload.trigger_source})",
        responder_hospital=None,
        latitude=payload.latitude,
        longitude=payload.longitude,
        user_agent=request.headers.get("user-agent") or "WearOS-Watch",
        suppressed=False,
    )

    contacts_res = await db.execute(
        select(EmergencyContact)
        .where(
            EmergencyContact.user_id == current_user.id,
            EmergencyContact.notify_on_scan == True,  # noqa: E712
        )
        .order_by(EmergencyContact.sort_order)
    )
    contacts = contacts_res.scalars().all()
    contact_data = [
        {
            "name": c.name,
            "phone": c.phone,
            "whatsapp_enabled": c.whatsapp_enabled,
        }
        for c in contacts
    ]

    contact_phones = [c["phone"] for c in contact_data if c.get("phone")]
    contact_fcm_tokens: dict[str, str] = {}
    if contact_phones:
        fcm_rows = (
            await db.execute(
                select(User.phone, User.fcm_token).where(
                    User.phone.in_(contact_phones),
                    User.fcm_token.isnot(None),
                )
            )
        ).all()
        contact_fcm_tokens = {r[0]: r[1] for r in fcm_rows if r[1]}

    from app.tasks.notification_tasks import _async_notify, notify_emergency_contacts

    patient_display_name = profile.full_name if profile.show_name and profile.full_name else "A Patient"

    try:
        notify_emergency_contacts.delay(
            scan_event_id=str(scan_event.id),
            user_id=str(current_user.id),
            qr_uid=qr_uid,
            patient_name=patient_display_name,
            fcm_token=current_user.fcm_token,
            contacts=contact_data,
            scan_time_iso=scan_event.scanned_at.isoformat(),
            maps_url=scan_event.google_maps_url,
            location_area=scan_event.location_area,
            responder_name=f"Wearable SOS ({payload.trigger_source})",
            contact_fcm_tokens=contact_fcm_tokens,
        )
    except Exception as queue_exc:
        logger.warning(
            "Celery dispatch unavailable for wearable SOS: %s — falling back to BackgroundTasks",
            queue_exc,
        )
        background_tasks.add_task(
            _async_notify,
            scan_event_id=str(scan_event.id),
            user_id=str(current_user.id),
            patient_name=patient_display_name,
            fcm_token=current_user.fcm_token,
            contacts=contact_data,
            scan_time=scan_event.scanned_at,
            maps_url=scan_event.google_maps_url,
            location_area=scan_event.location_area,
            responder_name=f"Wearable SOS ({payload.trigger_source})",
            contact_fcm_tokens=contact_fcm_tokens,
        )

    # Also sync active wearable devices with data-only FCM acknowledgment
    wearables_res = await db.execute(
        select(WearableDevice.token).where(
            WearableDevice.user_id == current_user.id,
            WearableDevice.is_active == True,  # noqa: E712
        )
    )
    wearable_tokens = [t for t in wearables_res.scalars().all() if t]
    sync_sent, _ = await send_wearable_data_push(
        wearable_tokens=wearable_tokens,
        event_type="wearable_sos_ack",
        payload={
            "scan_event_id": str(scan_event.id),
            "qr_uid": qr_uid,
            "maps_url": scan_event.google_maps_url or "",
        },
    )

    await db.commit()

    return WearableSosResponse(
        status="sos_triggered",
        scan_event_id=scan_event.id,
        qr_uid=qr_uid,
        notified_contacts=len(contact_data),
        wearable_sync_sent=sync_sent,
        maps_url=scan_event.google_maps_url,
        triggered_at=scan_event.scanned_at,
    )

