"""
Emergency SOS Panic Button API endpoints (Phase 9):
- POST /api/v1/sos/trigger
- POST /api/v1/sos/cancel
- GET  /api/v1/sos/active
"""
from datetime import datetime, timezone
import logging
import uuid

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.emergency_contact import EmergencyContact
from app.models.sos_event import SosEvent
from app.models.user import User
from app.schemas.sos import SosCancelRequest, SosEventResponse, SosTriggerRequest
from app.services import notification_service
from app.services.qr_service import get_or_create_profile

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/sos", tags=["Emergency SOS"])

SOS_CANCEL_GRACE_SECONDS = 10


def _ensure_utc(dt: datetime) -> datetime:
    return dt.replace(tzinfo=timezone.utc) if dt.tzinfo is None else dt.astimezone(timezone.utc)


def _compute_grace_remaining(triggered_at: datetime, status_str: str) -> int:
    if status_str != "active":
        return 0
    elapsed = (datetime.now(timezone.utc) - _ensure_utc(triggered_at)).total_seconds()
    remaining = int(SOS_CANCEL_GRACE_SECONDS - elapsed)
    return max(0, remaining)


def _build_maps_url(lat: float | None, lon: float | None) -> str | None:
    if lat is None or lon is None:
        return None
    return f"https://maps.google.com/?q={lat:.6f},{lon:.6f}"


async def fanout_sos_notifications(
    *,
    patient_name: str,
    triggered_at: datetime,
    maps_url: str | None,
    profile_link: str | None,
    contacts: list[EmergencyContact],
    contact_fcm_tokens: dict[str, str],
    patient_fcm_token: str | None,
) -> None:
    """Dispatches WhatsApp + FCM alerts (with Google Maps link) to all emergency contacts."""
    loc_label = maps_url or "Location unavailable"
    for c in contacts:
        if c.whatsapp_enabled and c.phone:
            await notification_service.send_whatsapp(
                phone=c.phone,
                patient_name=patient_name,
                scan_time=triggered_at,
                maps_url=maps_url,
                responder_name="SOS Panic Button",
                location_area=f"SOS Alert ({loc_label})",
            )
            if profile_link:
                await notification_service.send_custom_whatsapp(
                    c.phone,
                    (
                        f"URGENT SOS from {patient_name}! "
                        f"Location: {loc_label}. Emergency profile: {profile_link}"
                    ),
                )
        fcm_token = contact_fcm_tokens.get(c.phone)
        if fcm_token:
            await notification_service.send_emergency_contact_fcm(
                fcm_token=fcm_token,
                patient_name=patient_name,
                location_area="SOS Panic Alert",
                maps_url=maps_url,
                scan_time=triggered_at,
                responder_name="SOS Panic Button",
            )

    if patient_fcm_token:
        await notification_service.send_fcm_push(
            fcm_token=patient_fcm_token,
            location_area="SOS Triggered",
            scan_time=triggered_at,
            maps_url=maps_url,
            responder_name="Self SOS",
        )


async def notify_sos_false_alarm(
    *,
    patient_name: str,
    contacts: list[EmergencyContact],
    reason: str,
) -> None:
    """Notifies contacts that the SOS was cancelled within the grace window."""
    for c in contacts:
        if c.phone and c.whatsapp_enabled:
            await notification_service.send_custom_whatsapp(
                c.phone,
                f"FALSE ALARM: {patient_name} cancelled their SOS alert ({reason}). No emergency response needed.",
            )


def _to_sos_response(
    event: SosEvent,
    notified_contacts: int = 0,
) -> SosEventResponse:
    return SosEventResponse(
        id=event.id,
        user_id=event.user_id,
        lat=event.lat,
        lon=event.lon,
        battery_percent=event.battery_percent,
        profile_link=event.profile_link,
        maps_url=event.maps_url,
        status=event.status,
        triggered_at=event.triggered_at,
        resolved_at=event.resolved_at,
        grace_seconds_remaining=_compute_grace_remaining(
            event.triggered_at, event.status
        ),
        notified_contacts=notified_contacts,
    )


async def _get_user_contacts(db: AsyncSession, user_id: uuid.UUID) -> list[EmergencyContact]:
    res = await db.execute(
        select(EmergencyContact)
        .where(EmergencyContact.user_id == user_id)
        .order_by(EmergencyContact.sort_order)
    )
    return list(res.scalars().all())


@router.post("/trigger", response_model=SosEventResponse, status_code=status.HTTP_201_CREATED)
async def trigger_sos(
    payload: SosTriggerRequest,
    background_tasks: BackgroundTasks,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Create an active SOS emergency event with GPS coordinates, notify all
    emergency contacts (WhatsApp + FCM + Google Maps link), and start 10s cancel grace window.
    """
    profile = await get_or_create_profile(db, current_user)
    qr_uid = profile.qr_uid or ""
    now = datetime.now(timezone.utc)

    maps_url = _build_maps_url(payload.lat, payload.lon)
    profile_link = payload.profile_link or (
        f"{settings.app_base_url}/p/{qr_uid}" if qr_uid else settings.app_base_url
    )

    sos_event = SosEvent(
        id=uuid.uuid4(),
        tenant_id=getattr(current_user, "tenant_id", None),
        user_id=current_user.id,
        lat=payload.lat,
        lon=payload.lon,
        battery_percent=payload.battery_percent,
        profile_link=profile_link,
        maps_url=maps_url,
        status="active",
        triggered_at=now,
    )
    db.add(sos_event)
    await db.flush()

    contacts = await _get_user_contacts(db, current_user.id)
    contact_phones = [c.phone for c in contacts if c.phone]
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

    from app.api.v1.family import merge_guardian_recipients

    guardian_entries, contact_fcm_tokens = await merge_guardian_recipients(
        db,
        current_user.id,
        [
            {"name": c.name, "phone": c.phone, "whatsapp_enabled": c.whatsapp_enabled}
            for c in contacts
        ],
        contact_fcm_tokens,
    )
    existing_phones = {c.phone for c in contacts if c.phone}
    all_recipients = list(contacts)
    for g in guardian_entries:
        if g["phone"] not in existing_phones:
            all_recipients.append(
                EmergencyContact(
                    user_id=current_user.id,
                    name=g["name"],
                    relation="Family Guardian",
                    phone=g["phone"],
                    whatsapp_enabled=g["whatsapp_enabled"],
                    notify_on_scan=True,
                )
            )

    patient_name = profile.full_name if profile.full_name else "A Golden Hour User"

    await db.commit()

    background_tasks.add_task(
        fanout_sos_notifications,
        patient_name=patient_name,
        triggered_at=now,
        maps_url=maps_url,
        profile_link=profile_link,
        contacts=all_recipients,
        contact_fcm_tokens=contact_fcm_tokens,
        patient_fcm_token=current_user.fcm_token,
    )

    return _to_sos_response(sos_event, notified_contacts=len(all_recipients))


@router.post("/cancel", response_model=SosEventResponse)
async def cancel_sos(
    payload: SosCancelRequest,
    background_tasks: BackgroundTasks,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Cancel an active SOS within the 10-second grace period and notify contacts
    that it was a false alarm.
    """
    stmt = select(SosEvent).where(
        SosEvent.user_id == current_user.id,
        SosEvent.status == "active",
    )
    if payload.sos_event_id is not None:
        stmt = stmt.where(SosEvent.id == payload.sos_event_id)
    else:
        stmt = stmt.order_by(SosEvent.triggered_at.desc())

    res = await db.execute(stmt)
    sos_event = res.scalar_one_or_none()
    if sos_event is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active SOS event found",
        )

    now = datetime.now(timezone.utc)
    elapsed = (now - _ensure_utc(sos_event.triggered_at)).total_seconds()
    if elapsed > SOS_CANCEL_GRACE_SECONDS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"SOS grace period expired ({SOS_CANCEL_GRACE_SECONDS}s window exceeded)",
        )

    sos_event.status = "cancelled"
    sos_event.resolved_at = now
    db.add(sos_event)

    contacts = await _get_user_contacts(db, current_user.id)
    profile = await get_or_create_profile(db, current_user)
    patient_name = profile.full_name if profile.full_name else "A Golden Hour User"

    await db.commit()

    background_tasks.add_task(
        notify_sos_false_alarm,
        patient_name=patient_name,
        contacts=contacts,
        reason=payload.reason or "False alarm",
    )

    return _to_sos_response(sos_event, notified_contacts=len(contacts))


@router.get("/active", response_model=SosEventResponse | None)
async def get_active_sos(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Return the user's currently active SOS event, if any."""
    res = await db.execute(
        select(SosEvent)
        .where(
            SosEvent.user_id == current_user.id,
            SosEvent.status == "active",
        )
        .order_by(SosEvent.triggered_at.desc())
    )
    sos_event = res.scalar_one_or_none()
    if sos_event is None:
        return None
    return _to_sos_response(sos_event)

