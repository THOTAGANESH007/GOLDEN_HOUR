"""
QR endpoints: generate, regenerate, and the critical public scan endpoint.
"""
from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.middleware.rate_limiter import limiter
from app.models.user import User
from app.services import qr_service
from app.services.qr_service import get_or_create_profile

router = APIRouter(prefix="/qr", tags=["QR Code"])


# ── POST /qr/generate ─────────────────────────────────────────────────────────

@router.post("/generate", status_code=status.HTTP_201_CREATED)
async def generate_qr(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Create or retrieve the patient's QR UID."""
    profile = await get_or_create_profile(db, current_user)
    return {"qr_uid": profile.qr_uid, "qr_url": _build_url(profile.qr_uid)}


# ── POST /qr/regenerate ───────────────────────────────────────────────────────

@router.post("/regenerate")
async def regenerate_qr(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Invalidate current UID and issue a new one. Old URL → 404."""
    profile = await get_or_create_profile(db, current_user)
    profile = await qr_service.regenerate_qr(db, profile)
    return {
        "qr_uid": profile.qr_uid,
        "qr_url": _build_url(profile.qr_uid),
        "message": "QR regenerated — old URL is now invalid",
    }


# ── GET /qr/public/{uid} ──────────────────────────────────────────────────────

@router.get("/public/{uid}")
@limiter.limit("20/hour")
async def public_scan(
    uid: str,
    request: Request,
    background_tasks: BackgroundTasks,
    responder_name: str | None = None,
    responder_hospital: str | None = None,
    latitude: float | None = None,
    longitude: float | None = None,
    db: AsyncSession = Depends(get_db),
):
    """
    **PUBLIC — no auth required.**
    Called by the React responder web app on page load.

    1. Returns the patient's safe medical data
    2. Logs the scan event
    3. Enqueues Celery notification task (with fallback to BackgroundTasks)
    """
    # 1. Look up profile
    profile = await qr_service.get_profile_by_uid(db, uid)
    if profile is None:
        # Check if UID exists but is deactivated
        from sqlalchemy import select
        from app.models.profile import Profile
        result = await db.execute(select(Profile).where(Profile.qr_uid == uid))
        exists = result.scalar_one_or_none()
        if exists:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="QR_DEACTIVATED",
            )
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="QR_NOT_FOUND")

    # 2. Check deduplication
    suppressed = await qr_service.is_duplicate_scan(db, uid)

    # 3. Log scan event
    user_agent = request.headers.get("user-agent")
    scan_event = await qr_service.log_scan_event(
        db=db,
        user_id=profile.user_id,
        qr_uid=uid,
        responder_name=responder_name,
        responder_hospital=responder_hospital,
        latitude=latitude,
        longitude=longitude,
        user_agent=user_agent,
        suppressed=suppressed,
    )

    # 4. Enqueue notification task (only if not suppressed)
    if not suppressed:
        from app.models.emergency_contact import EmergencyContact
        from sqlalchemy import select as sa_select

        result = await db.execute(
            sa_select(EmergencyContact)
            .where(
                EmergencyContact.user_id == profile.user_id,
                EmergencyContact.notify_on_scan == True,  # noqa: E712
            )
            .order_by(EmergencyContact.sort_order)
        )
        contacts = result.scalars().all()
        contact_data = [
            {
                "name": c.name,
                "phone": c.phone,
                "whatsapp_enabled": c.whatsapp_enabled,
            }
            for c in contacts
        ]

        from app.tasks.notification_tasks import notify_emergency_contacts, _async_notify
        from app.models.user import User as UserModel
        import logging

        logger = logging.getLogger(__name__)

        user_result = await db.execute(
            sa_select(UserModel).where(UserModel.id == profile.user_id)
        )
        user = user_result.scalar_one_or_none()
        patient_display_name = profile.full_name if profile.show_name else "A Patient"
        maps_url = scan_event.google_maps_url

        # Check if any emergency contacts have Golden Hour app installed
        contact_phones = [c["phone"] for c in contact_data if c.get("phone")]
        contact_fcm_tokens = {}
        if contact_phones:
            contact_fcm_rows = (
                await db.execute(
                    sa_select(UserModel.phone, UserModel.fcm_token).where(
                        UserModel.phone.in_(contact_phones),
                        UserModel.fcm_token.isnot(None),
                    )
                )
            ).all()
            contact_fcm_tokens = {r[0]: r[1] for r in contact_fcm_rows if r[1]}

        # Extend notification recipients with active guardian-role family members
        from app.api.v1.family import merge_guardian_recipients
        contact_data, contact_fcm_tokens = await merge_guardian_recipients(
            db, profile.user_id, contact_data, contact_fcm_tokens
        )

        try:
            notify_emergency_contacts.delay(
                scan_event_id=str(scan_event.id),
                user_id=str(profile.user_id),
                qr_uid=uid,
                patient_name=patient_display_name,
                fcm_token=user.fcm_token if user else None,
                contacts=contact_data,
                scan_time_iso=scan_event.scanned_at.isoformat(),
                maps_url=maps_url,
                location_area=scan_event.location_area,
                responder_name=responder_name,
                contact_fcm_tokens=contact_fcm_tokens,
            )
            logger.info("Notification task enqueued to Celery for scan %s", scan_event.id)
        except Exception as queue_exc:
            logger.warning(
                "Celery broker dispatch failed: %s — falling back to FastAPI BackgroundTasks",
                queue_exc,
            )
            background_tasks.add_task(
                _async_notify,
                scan_event_id=str(scan_event.id),
                user_id=str(profile.user_id),
                patient_name=patient_display_name,
                fcm_token=user.fcm_token if user else None,
                contacts=contact_data,
                scan_time=scan_event.scanned_at,
                maps_url=maps_url,
                location_area=scan_event.location_area,
                responder_name=responder_name,
                contact_fcm_tokens=contact_fcm_tokens,
            )

    # 5. Build and return safe public data
    data = await qr_service.get_safe_public_data(db, profile, scan_event.id)
    return data


# ── PATCH /qr/public/scan/{scan_event_id} ──────────────────────────────────────

from pydantic import BaseModel
import uuid


class PublicScanUpdateRequest(BaseModel):
    responder_name: str | None = None
    responder_hospital: str | None = None
    latitude: float | None = None
    longitude: float | None = None
    is_false_alarm: bool | None = None


@router.patch("/public/scan/{scan_event_id}")
async def update_public_scan(
    scan_event_id: uuid.UUID,
    payload: PublicScanUpdateRequest,
    db: AsyncSession = Depends(get_db),
):
    """Allow responder page to update responder details, captured GPS, or report a false alarm."""
    from sqlalchemy import select as sa_select
    from app.models.scan_event import ScanEvent

    result = await db.execute(
        sa_select(ScanEvent).where(ScanEvent.id == scan_event_id)
    )
    event = result.scalar_one_or_none()
    if not event:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Scan event not found",
        )

    if payload.responder_name is not None:
        event.responder_name = payload.responder_name.strip()
    if payload.responder_hospital is not None:
        event.responder_hospital = payload.responder_hospital.strip()
    if payload.is_false_alarm is not None:
        event.is_false_alarm = payload.is_false_alarm

    if payload.latitude is not None and payload.longitude is not None:
        event.latitude = payload.latitude
        event.longitude = payload.longitude
        event.google_maps_url = f"https://www.google.com/maps?q={payload.latitude},{payload.longitude}"
        from app.services.qr_service import reverse_geocode
        resolved_area = await reverse_geocode(payload.latitude, payload.longitude)
        if resolved_area:
            event.location_area = resolved_area

    await db.commit()
    await db.refresh(event)

    return {
        "status": "updated",
        "scan_event_id": str(event.id),
        "responder_name": event.responder_name,
        "responder_hospital": event.responder_hospital,
        "google_maps_url": event.google_maps_url,
        "location_area": event.location_area,
        "is_false_alarm": event.is_false_alarm,
    }


def _build_url(uid: str | None) -> str:
    from app.config import get_settings
    s = get_settings()
    return f"{s.app_base_url}/p/{uid}"
