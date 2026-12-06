"""
Profile endpoints: CRUD for patient profile, privacy, contacts, QR status.
"""
import uuid

from datetime import date
from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.services.storage_service import StorageService
from app.middleware.auth_middleware import get_current_user
from app.models.emergency_contact import EmergencyContact
from app.models.profile import Profile
from app.models.user import User
from app.schemas.profile import (
    EmergencyContactCreate,
    EmergencyContactResponse,
    EmergencyContactUpdate,
    PrivacyUpdate,
    ProfileCompletionResponse,
    ProfileResponse,
    ProfileUpdate,
    QRStatusUpdate,
)
from app.services.analytics_service import analytics_service
from app.services.qr_service import get_or_create_profile

router = APIRouter(prefix="/profile", tags=["Profile"])


# ── Helpers ────────────────────────────────────────────────────────────────────

def _completion_score(profile: Profile, contact_count: int = 0) -> ProfileCompletionResponse:
    fields = {
        "blood_group": bool(profile.blood_group),
        "full_name": bool(profile.full_name),
        "age": bool(profile.date_of_birth),
        "gender": bool(profile.gender),
        "allergies": profile.allergies is not None,
        "chronic_conditions": profile.chronic_conditions is not None,
        "medications": profile.medications is not None,
        "emergency_contacts": contact_count >= 1,
    }
    missing = [k for k, v in fields.items() if not v]
    filled = len(fields) - len(missing)
    score = int((filled / len(fields)) * 100)
    return ProfileCompletionResponse(score=score, missing=missing)


def _attach_computed_age(profile: Profile) -> None:
    if profile.date_of_birth:
        today = date.today()
        calculated_age = today.year - profile.date_of_birth.year - (
            (today.month, today.day) < (profile.date_of_birth.month, profile.date_of_birth.day)
        )
        setattr(profile, "age", max(0, calculated_age))
    else:
        setattr(profile, "age", None)


async def _get_profile(db: AsyncSession, user: User) -> Profile:
    result = await db.execute(select(Profile).where(Profile.user_id == user.id))
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Profile not found")
    return profile


# ── GET /profile/me ────────────────────────────────────────────────────────────

@router.get("/me", response_model=ProfileResponse)
async def get_my_profile(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await get_or_create_profile(db, current_user)
    _attach_computed_age(profile)
    return profile


# ── PUT /profile/me ────────────────────────────────────────────────────────────

@router.put("/me", response_model=ProfileResponse)
async def update_profile(
    body: ProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await _get_profile(db, current_user)
    update_data = body.model_dump(exclude_unset=True)

    # If age is supplied, translate to approximate date_of_birth (Jan 1 of birth year)
    if "age" in update_data:
        age_val = update_data.pop("age")
        if age_val is not None:
            today = date.today()
            profile.date_of_birth = date(today.year - age_val, 1, 1)

    # Convert MedicationItem list → plain dicts for JSON column
    if "medications" in update_data and update_data["medications"]:
        update_data["medications"] = [
            m if isinstance(m, dict) else m.model_dump()
            for m in update_data["medications"]
        ]

    for field, value in update_data.items():
        setattr(profile, field, value)

    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    _attach_computed_age(profile)
    return profile


# ── PATCH /profile/me/privacy ──────────────────────────────────────────────────

@router.patch("/me/privacy", response_model=ProfileResponse)
async def update_privacy(
    body: PrivacyUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await _get_profile(db, current_user)
    for field, value in body.model_dump(exclude_unset=True).items():
        setattr(profile, field, value)
    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    _attach_computed_age(profile)
    return profile


# ── POST & DELETE /profile/photo (+ /me/photo aliases) ────────────────────────

ALLOWED_PHOTO_EXTENSIONS = {".png", ".jpg", ".jpeg"}
ALLOWED_PHOTO_MIMES = {"image/jpeg", "image/jpg", "image/png"}
MAX_PHOTO_SIZE = 2 * 1024 * 1024  # 2 MB
THUMBNAIL_SIZE = (128, 128)


def _generate_thumbnail_bytes(contents: bytes, ext: str) -> bytes | None:
    """Create a 128x128 thumbnail for list views using Pillow."""
    try:
        import io
        from PIL import Image

        with Image.open(io.BytesIO(contents)) as img:
            img = img.convert("RGB") if ext in {".jpg", ".jpeg"} else img.convert("RGBA")
            img.thumbnail(THUMBNAIL_SIZE)
            buf = io.BytesIO()
            fmt = "JPEG" if ext in {".jpg", ".jpeg"} else "PNG"
            img.save(buf, format=fmt)
            return buf.getvalue()
    except Exception:
        return None


async def _handle_upload_photo(
    file: UploadFile,
    current_user: User,
    db: AsyncSession,
) -> Profile:
    import os

    ext = os.path.splitext(file.filename or "")[1].lower()
    if ext not in ALLOWED_PHOTO_EXTENSIONS:
        raise HTTPException(
            status_code=400,
            detail=f"Invalid image extension. Allowed: {', '.join(sorted(ALLOWED_PHOTO_EXTENSIONS))}",
        )

    content_type = (file.content_type or "").lower()
    if content_type not in ALLOWED_PHOTO_MIMES:
        raise HTTPException(
            status_code=400,
            detail=f"Invalid MIME type. Allowed: {', '.join(sorted(ALLOWED_PHOTO_MIMES))}",
        )

    contents = await file.read()
    if len(contents) > MAX_PHOTO_SIZE:
        raise HTTPException(status_code=400, detail="Image exceeds maximum 2 MB limit")

    profile = await _get_profile(db, current_user)
    storage = StorageService()
    filename = file.filename or "avatar.png"
    storage_path, public_url = await storage.save_file(
        user_id=current_user.id,
        filename=filename,
        contents=contents,
        mime_type=content_type,
    )

    thumb_url: str | None = None
    thumb_bytes = _generate_thumbnail_bytes(contents, ext)
    if thumb_bytes:
        _, thumb_url = await storage.save_file(
            user_id=current_user.id,
            filename=f"thumb_{filename}",
            contents=thumb_bytes,
            mime_type=content_type,
        )

    profile.photo_url = public_url
    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    _attach_computed_age(profile)
    setattr(profile, "thumbnail_url", thumb_url)
    return profile


async def _handle_delete_photo(
    current_user: User,
    db: AsyncSession,
) -> Profile:
    profile = await _get_profile(db, current_user)
    existing_url = profile.photo_url
    if existing_url and "/raw/" in existing_url:
        storage_path = existing_url.split("/raw/", 1)[1]
        storage = StorageService()
        await storage.delete_file(storage_path)
        parts = storage_path.rsplit("/", 1)
        if len(parts) == 2 and "_" in parts[1]:
            orig_name = parts[1].split("_", 1)[1]
            # Attempt best-effort thumbnail cleanup if exact match unknown
            await storage.delete_file(f"{parts[0]}/thumb_{orig_name}")

    profile.photo_url = None
    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    _attach_computed_age(profile)
    setattr(profile, "thumbnail_url", None)
    return profile


@router.post("/photo", response_model=ProfileResponse)
async def upload_profile_photo_v2(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await _handle_upload_photo(file, current_user, db)


@router.post("/me/photo", response_model=ProfileResponse)
async def upload_profile_photo(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await _handle_upload_photo(file, current_user, db)


@router.delete("/photo", response_model=ProfileResponse)
async def delete_profile_photo_v2(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await _handle_delete_photo(current_user, db)


@router.delete("/me/photo", response_model=ProfileResponse)
async def delete_profile_photo(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await _handle_delete_photo(current_user, db)


# ── PATCH /profile/me/status ───────────────────────────────────────────────────

@router.patch("/me/status", response_model=ProfileResponse)
async def update_qr_status(
    body: QRStatusUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await _get_profile(db, current_user)
    profile.qr_is_active = body.qr_is_active
    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    _attach_computed_age(profile)
    await analytics_service.log_admin_event(
        event_name="admin_qr_status_toggled",
        user_id=str(current_user.id),
        params={"qr_is_active": body.qr_is_active},
    )
    return profile


# ── GET /profile/completion ────────────────────────────────────────────────────

@router.get("/completion", response_model=ProfileCompletionResponse)
async def get_completion(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    profile = await _get_profile(db, current_user)
    contact_res = await db.execute(
        select(func.count(EmergencyContact.id)).where(EmergencyContact.user_id == current_user.id)
    )
    contact_count = contact_res.scalar_one_or_none() or 0
    return _completion_score(profile, contact_count)


# ── Emergency Contacts ─────────────────────────────────────────────────────────

@router.get("/contacts", response_model=list[EmergencyContactResponse])
async def list_contacts(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(EmergencyContact)
        .where(EmergencyContact.user_id == current_user.id)
        .order_by(EmergencyContact.sort_order)
    )
    return result.scalars().all()


@router.post(
    "/contacts",
    response_model=EmergencyContactResponse,
    status_code=status.HTTP_201_CREATED,
)
async def add_contact(
    body: EmergencyContactCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # Enforce max 5 contacts
    result = await db.execute(
        select(EmergencyContact).where(EmergencyContact.user_id == current_user.id)
    )
    existing = result.scalars().all()
    if len(existing) >= 5:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Maximum 5 emergency contacts allowed",
        )

    contact = EmergencyContact(user_id=current_user.id, **body.model_dump())
    db.add(contact)
    await db.flush()
    return contact


@router.put("/contacts/{contact_id}", response_model=EmergencyContactResponse)
async def update_contact(
    contact_id: uuid.UUID,
    body: EmergencyContactUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(EmergencyContact).where(
            EmergencyContact.id == contact_id,
            EmergencyContact.user_id == current_user.id,
        )
    )
    contact = result.scalar_one_or_none()
    if not contact:
        raise HTTPException(status_code=404, detail="Contact not found")

    for field, value in body.model_dump(exclude_unset=True).items():
        setattr(contact, field, value)
    db.add(contact)
    return contact


@router.delete("/contacts/{contact_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_contact(
    contact_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(EmergencyContact).where(
            EmergencyContact.id == contact_id,
            EmergencyContact.user_id == current_user.id,
        )
    )
    contact = result.scalar_one_or_none()
    if not contact:
        raise HTTPException(status_code=404, detail="Contact not found")
    await db.delete(contact)
    return None
