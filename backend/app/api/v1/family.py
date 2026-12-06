"""
Family Dashboard (Shared Access) API endpoints (Phase 12):
- POST   /api/v1/family/invite                  — user invites family member by phone/email
- POST   /api/v1/family/accept/{invite_id}      — family member accepts invite
- POST   /api/v1/family/decline/{invite_id}     — family member declines invite
- GET    /api/v1/family/members                 — list linked family members (for profile owner)
- GET    /api/v1/family/profiles                — list profiles I'm linked/invited to (for member)
- GET    /api/v1/family/member/{user_id}/profile — read-only emergency profile (+ scans for guardian)
- DELETE /api/v1/family/link/{link_id}          — revoke access
"""
from datetime import datetime, timezone
import logging
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.family_link import FamilyLink
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.schemas.family import (
    FamilyInviteRequest,
    FamilyLinkResponse,
    FamilyLocationSummary,
    FamilyScanSummary,
    FamilySharedProfileResponse,
)
from app.services import location_service

logger = logging.getLogger(__name__)
settings = get_settings()

router = APIRouter(prefix="/family", tags=["Family Dashboard"])


def _to_link_response(
    link: FamilyLink,
    owner_profile: Profile | None = None,
) -> FamilyLinkResponse:
    owner_name: str | None = None
    owner_blood_group: str | None = None
    owner_qr_uid: str | None = None
    if owner_profile is not None:
        owner_name = (
            owner_profile.full_name
            if getattr(owner_profile, "show_name", True)
            else "Golden Hour Member"
        )
        owner_blood_group = owner_profile.blood_group
        owner_qr_uid = owner_profile.qr_uid

    return FamilyLinkResponse(
        id=link.id,
        user_id=link.user_id,
        member_id=link.member_id,
        invited_contact=link.invited_contact,
        invited_name=link.invited_name,
        role=link.role,  # type: ignore[arg-type]
        status=link.status,  # type: ignore[arg-type]
        invited_at=link.invited_at,
        accepted_at=link.accepted_at,
        invite_url=f"{settings.app_base_url}/family/accept/{link.id}",
        owner_name=owner_name,
        owner_blood_group=owner_blood_group,
        owner_qr_uid=owner_qr_uid,
    )


async def merge_guardian_recipients(
    db: AsyncSession,
    owner_user_id: uuid.UUID,
    contact_data: list[dict],
    contact_fcm_tokens: dict[str, str],
) -> tuple[list[dict], dict[str, str]]:
    """
    Append active `guardian`-role family members to notification recipient lists
    on QR scan or SOS alerts without duplicating existing contacts.
    """
    try:
        rows = (
            await db.execute(
                select(FamilyLink, User)
                .join(User, FamilyLink.member_id == User.id)
                .where(
                    FamilyLink.user_id == owner_user_id,
                    FamilyLink.role == "guardian",
                    FamilyLink.status == "active",
                )
            )
        ).all()
    except Exception as exc:
        logger.debug("Skipping guardian lookup for user %s: %s", owner_user_id, exc)
        return contact_data, contact_fcm_tokens

    updated_contacts = list(contact_data)
    updated_tokens = dict(contact_fcm_tokens)
    existing_phones = {c.get("phone") for c in updated_contacts if c.get("phone")}

    for link, member_user in rows:
        recipient_key = member_user.phone or f"guardian:{member_user.id}"
        if recipient_key not in existing_phones:
            updated_contacts.append(
                {
                    "name": link.invited_name or "Family Guardian",
                    "phone": recipient_key,
                    "whatsapp_enabled": bool(member_user.phone),
                }
            )
            existing_phones.add(recipient_key)
        if member_user.fcm_token:
            updated_tokens[recipient_key] = member_user.fcm_token

    return updated_contacts, updated_tokens


@router.post(
    "/invite",
    response_model=FamilyLinkResponse,
    status_code=status.HTTP_201_CREATED,
)
async def invite_family_member(
    body: FamilyInviteRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact = body.contact
    if contact in {
        current_user.phone,
        current_user.email.lower() if current_user.email else None,
    }:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot invite yourself as a family member",
        )

    # Optionally match an existing registered user by phone or email
    user_res = await db.execute(
        select(User).where(or_(User.phone == contact, User.email == contact))
    )
    matched_user = user_res.scalar_one_or_none()
    if matched_user and matched_user.id == current_user.id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot invite yourself as a family member",
        )

    now = datetime.now(timezone.utc)
    link = FamilyLink(
        id=uuid.uuid4(),
        tenant_id=getattr(current_user, "tenant_id", None),
        user_id=current_user.id,
        member_id=matched_user.id if matched_user else None,
        invited_contact=contact,
        invited_name=body.name.strip() if body.name else None,
        role=body.role,
        status="pending",
        invited_at=now,
        accepted_at=None,
    )
    db.add(link)
    await db.commit()
    return _to_link_response(link)


@router.post("/accept/{invite_id}", response_model=FamilyLinkResponse)
async def accept_family_invite(
    invite_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(select(FamilyLink).where(FamilyLink.id == invite_id))
    link = res.scalar_one_or_none()
    if not link:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Family invite not found",
        )
    if link.user_id == current_user.id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Owner cannot accept their own family invite",
        )
    if link.member_id is not None and link.member_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This invitation belongs to another user",
        )
    if link.status == "declined":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="This invitation has already been declined",
        )

    link.member_id = current_user.id
    link.status = "active"
    link.accepted_at = datetime.now(timezone.utc)
    db.add(link)
    await db.commit()

    profile_res = await db.execute(
        select(Profile).where(Profile.user_id == link.user_id)
    )
    owner_profile = profile_res.scalar_one_or_none()
    return _to_link_response(link, owner_profile)


@router.post("/decline/{invite_id}", response_model=FamilyLinkResponse)
async def decline_family_invite(
    invite_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(select(FamilyLink).where(FamilyLink.id == invite_id))
    link = res.scalar_one_or_none()
    if not link:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Family invite not found",
        )
    if link.member_id is not None and link.member_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This invitation belongs to another user",
        )
    link.status = "declined"
    db.add(link)
    await db.commit()
    return _to_link_response(link)


@router.get("/members", response_model=list[FamilyLinkResponse])
async def list_family_members(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(FamilyLink)
        .where(
            FamilyLink.user_id == current_user.id,
            FamilyLink.status != "declined",
        )
        .order_by(FamilyLink.invited_at.desc())
    )
    return [_to_link_response(link) for link in res.scalars().all()]


@router.get("/profiles", response_model=list[FamilyLinkResponse])
async def list_shared_profiles(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_filters = [FamilyLink.member_id == current_user.id]
    if current_user.phone:
        contact_filters.append(FamilyLink.invited_contact == current_user.phone)
    if current_user.email:
        contact_filters.append(
            FamilyLink.invited_contact == current_user.email.lower()
        )

    res = await db.execute(
        select(FamilyLink)
        .where(
            or_(*contact_filters),
            FamilyLink.user_id != current_user.id,
            FamilyLink.status != "declined",
        )
        .order_by(FamilyLink.invited_at.desc())
    )
    links = list(res.scalars().all())
    if not links:
        return []

    owner_ids = list({link.user_id for link in links})
    prof_res = await db.execute(
        select(Profile).where(Profile.user_id.in_(owner_ids))
    )
    profiles_by_user = {p.user_id: p for p in prof_res.scalars().all()}
    return [_to_link_response(link, profiles_by_user.get(link.user_id)) for link in links]


@router.get("/member/{user_id}/profile", response_model=FamilySharedProfileResponse)
async def get_shared_member_profile(
    user_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    link_res = await db.execute(
        select(FamilyLink).where(
            FamilyLink.user_id == user_id,
            FamilyLink.member_id == current_user.id,
            FamilyLink.status == "active",
        )
    )
    link = link_res.scalar_one_or_none()
    if not link:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Active family access link required to view this profile",
        )

    prof_res = await db.execute(select(Profile).where(Profile.user_id == user_id))
    profile = prof_res.scalar_one_or_none()
    if not profile:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Family member profile not found",
        )

    recent_scans: list[FamilyScanSummary] = []
    if link.role == "guardian":
        scans_res = await db.execute(
            select(ScanEvent)
            .where(ScanEvent.user_id == user_id)
            .order_by(ScanEvent.scanned_at.desc())
            .limit(10)
        )
        for s in scans_res.scalars().all():
            recent_scans.append(
                FamilyScanSummary(
                    id=s.id,
                    qr_uid=s.qr_uid,
                    scanned_at=s.scanned_at,
                    location_area=s.location_area,
                    google_maps_url=s.google_maps_url,
                    responder_name=s.responder_name,
                    responder_hospital=s.responder_hospital,
                )
            )

    live_loc: FamilyLocationSummary | None = None
    loc_data = await location_service.get_location(str(user_id))
    if loc_data and loc_data.get("is_sharing", False):
        live_loc = FamilyLocationSummary(
            latitude=float(loc_data["latitude"]),
            longitude=float(loc_data["longitude"]),
            timestamp=str(loc_data["timestamp"]),
            is_sharing=True,
        )

    # Strictly respect patient's privacy toggle settings
    return FamilySharedProfileResponse(
        user_id=profile.user_id,
        role=link.role,  # type: ignore[arg-type]
        qr_uid=profile.qr_uid,
        full_name=profile.full_name if getattr(profile, "show_name", True) else None,
        date_of_birth=(
            profile.date_of_birth if getattr(profile, "show_dob", True) else None
        ),
        gender=profile.gender,
        photo_url=profile.photo_url if getattr(profile, "show_photo", True) else None,
        blood_group=profile.blood_group,
        allergies=list(profile.allergies or []),
        chronic_conditions=list(profile.chronic_conditions or []),
        medications=list(profile.medications or []),
        doctor_name=profile.doctor_name,
        doctor_phone=profile.doctor_phone,
        recent_scans=recent_scans,
        live_location=live_loc,
    )


@router.delete("/link/{link_id}", status_code=status.HTTP_204_NO_CONTENT)
async def revoke_family_link(
    link_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    res = await db.execute(
        select(FamilyLink).where(
            FamilyLink.id == link_id,
            or_(
                FamilyLink.user_id == current_user.id,
                FamilyLink.member_id == current_user.id,
            ),
        )
    )
    link = res.scalar_one_or_none()
    if not link:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Family link not found",
        )
    await db.delete(link)
    await db.commit()
    return None
