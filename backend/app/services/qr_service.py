"""
QR service — UID generation, public scan handler.
"""
import random
import string
import uuid
from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.models.emergency_contact import EmergencyContact

settings = get_settings()

_UID_CHARS = string.ascii_uppercase + string.digits  # A-Z 0-9


def generate_uid(length: int = 8) -> str:
    """Generate a random 8-character alphanumeric UID."""
    return "".join(random.choices(_UID_CHARS, k=length))


async def _ensure_unique_uid(db: AsyncSession) -> str:
    """Keep generating until we get a UID not already in the DB."""
    for _ in range(10):
        uid = generate_uid()
        result = await db.execute(select(Profile).where(Profile.qr_uid == uid))
        if result.scalar_one_or_none() is None:
            return uid
    raise RuntimeError("Could not generate a unique QR UID after 10 attempts")


async def get_or_create_profile(
    db: AsyncSession,
    user: User,
    full_name: str | None = None,
    photo_url: str | None = None,
) -> Profile:
    """Return existing profile or create a blank one."""
    result = await db.execute(select(Profile).where(Profile.user_id == user.id))
    profile = result.scalar_one_or_none()

    if profile is None:
        uid = await _ensure_unique_uid(db)
        profile = Profile(
            user_id=user.id,
            qr_uid=uid,
            full_name=full_name,
            photo_url=photo_url,
        )
        db.add(profile)
        await db.flush()
    else:
        if full_name and not profile.full_name:
            profile.full_name = full_name
        if photo_url and not profile.photo_url:
            profile.photo_url = photo_url
        db.add(profile)

    return profile


async def regenerate_qr(db: AsyncSession, profile: Profile) -> Profile:
    """Invalidate current UID, assign a new one."""
    profile.qr_uid = await _ensure_unique_uid(db)
    db.add(profile)
    return profile


async def get_profile_by_uid(db: AsyncSession, uid: str) -> Profile | None:
    result = await db.execute(
        select(Profile).where(Profile.qr_uid == uid, Profile.qr_is_active == True)  # noqa: E712
    )
    return result.scalar_one_or_none()


async def is_duplicate_scan(db: AsyncSession, uid: str) -> bool:
    """True if same UID scanned within the dedup window."""
    window = datetime.now(timezone.utc) - timedelta(
        minutes=settings.notification_dedup_minutes
    )
    result = await db.execute(
        select(ScanEvent).where(
            ScanEvent.qr_uid == uid,
            ScanEvent.scanned_at >= window,
            ScanEvent.notification_suppressed == False,  # noqa: E712
        )
    )
    return result.scalar_one_or_none() is not None


async def reverse_geocode(latitude: float | None, longitude: float | None) -> str | None:
    """Reverse geocode GPS coordinates into a clean, human-readable locality / city name."""
    if latitude is None or longitude is None:
        return None
    import httpx
    import logging
    _log = logging.getLogger(__name__)
    try:
        url = f"https://nominatim.openstreetmap.org/reverse?lat={latitude}&lon={longitude}&format=json&addressdetails=1"
        headers = {
            "User-Agent": "GoldenHour-EmergencyApp/1.0 (emergency-medical-id)"
        }
        async with httpx.AsyncClient(timeout=4.0) as client:
            resp = await client.get(url, headers=headers)
            if resp.status_code == 200:
                data = resp.json()
                address = data.get("address", {})

                local = (
                    address.get("suburb")
                    or address.get("neighbourhood")
                    or address.get("residential")
                    or address.get("road")
                )
                city = (
                    address.get("city")
                    or address.get("town")
                    or address.get("village")
                    or address.get("county")
                    or address.get("state_district")
                )
                state = address.get("state")

                parts = [p.strip() for p in [local, city, state] if p and p.strip()]
                if len(parts) >= 2:
                    return f"{parts[0]}, {parts[1]}"
                elif parts:
                    return parts[0]

                display = data.get("display_name")
                if display:
                    display_parts = [p.strip() for p in display.split(",") if p.strip()]
                    return ", ".join(display_parts[:2])
    except Exception as exc:
        _log.warning("Reverse geocoding error: %s", exc)
    return None


async def log_scan_event(
    db: AsyncSession,
    user_id: uuid.UUID,
    qr_uid: str,
    responder_name: str | None,
    responder_hospital: str | None,
    latitude: float | None,
    longitude: float | None,
    user_agent: str | None,
    suppressed: bool = False,
) -> ScanEvent:
    """Create and persist a scan event record."""
    device_type = _parse_device_type(user_agent)
    maps_url = None
    location_area = None
    if latitude and longitude:
        maps_url = f"https://www.google.com/maps?q={latitude},{longitude}"
        location_area = await reverse_geocode(latitude, longitude)

    event = ScanEvent(
        user_id=user_id,
        qr_uid=qr_uid,
        responder_name=responder_name,
        responder_hospital=responder_hospital,
        latitude=latitude,
        longitude=longitude,
        location_area=location_area,
        google_maps_url=maps_url,
        user_agent=user_agent,
        device_type=device_type,
        notification_suppressed=suppressed,
    )
    db.add(event)
    await db.flush()
    return event


def _parse_device_type(user_agent: str | None) -> str:
    if not user_agent:
        return "unknown"
    ua = user_agent.lower()
    if "mobile" in ua or "android" in ua or "iphone" in ua:
        return "mobile"
    if "tablet" in ua or "ipad" in ua:
        return "tablet"
    return "desktop"


async def get_safe_public_data(
    db: AsyncSession, profile: Profile, scan_event_id: uuid.UUID
) -> dict:
    """Build the safe dictionary returned to the responder web app."""
    # Fetch contacts
    result = await db.execute(
        select(EmergencyContact)
        .where(EmergencyContact.user_id == profile.user_id)
        .order_by(EmergencyContact.sort_order)
    )
    contacts = result.scalars().all()

    age = None
    if getattr(profile, "show_dob", True) and profile.date_of_birth:
        from datetime import date
        today = date.today()
        age = today.year - profile.date_of_birth.year - (
            (today.month, today.day) < (profile.date_of_birth.month, profile.date_of_birth.day)
        )

    return {
        "full_name": profile.full_name if profile.show_name else None,
        "photo_url": profile.photo_url if getattr(profile, "show_photo", False) else None,
        "age": age,
        "blood_group": profile.blood_group,
        "allergies": profile.allergies or [],
        "chronic_conditions": profile.chronic_conditions or [],
        "medications": profile.medications or [],
        "past_surgeries": profile.past_surgeries or [],
        "implants": profile.implants or [],
        "is_organ_donor": profile.is_organ_donor,
        "doctor_name": profile.doctor_name,
        "doctor_phone": profile.doctor_phone,
        "insurance_info": (
            profile.insurance_info
            if getattr(profile, "show_insurance", True)
            else None
        ),
        "contacts": [
            {
                "name": c.name,
                "relation": c.relation,
                "phone": c.phone,
                "whatsapp_enabled": c.whatsapp_enabled,
            }
            for c in contacts
        ],
        "qr_uid": profile.qr_uid,
        "scan_event_id": str(scan_event_id),
    }
