"""
Profile Completion Nudges & Periodic Staleness/Re-engagement Celery Task (Phase 18).
Evaluates:
1. Incomplete profiles (score < 80%)
2. Outdated profiles / medications (> 90 days since last update: "Is your info up to date?")
3. Inactive users (> 30 days since last app activity)
Strict 7-day cooldown enforced via `profile.last_nudge_at`.
"""
import asyncio
from datetime import datetime, timedelta, timezone
import logging

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.notifications import create_in_app_notification
from app.database import AsyncSessionLocal
from app.models.emergency_contact import EmergencyContact
from app.models.profile import Profile
from app.models.user import User
from app.schemas.notification import CATEGORY_SAFETY_TIP, INBOX_TYPE_PROFILE_NUDGE
from app.services.notification_service import send_enhanced_push
from app.tasks.celery_app import celery_app

logger = logging.getLogger(__name__)

NUDGE_COOLDOWN_DAYS = 7
STALENESS_DAYS = 90
INACTIVITY_DAYS = 30
MIN_COMPLETION_SCORE = 80


def _ensure_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def compute_profile_completion_score(profile: Profile, contact_count: int) -> int:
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
    filled = sum(1 for v in fields.values() if v)
    return int((filled / len(fields)) * 100)


def determine_nudge_reason(
    profile: Profile,
    user: User,
    contact_count: int,
    *,
    now: datetime,
) -> tuple[str, str, str] | None:
    """
    Returns `(reason_code, title, body)` if a nudge should be sent, or `None` if
    none of the rules match or the 7-day cooldown has not elapsed.
    """
    last_nudge = _ensure_utc(getattr(profile, "last_nudge_at", None))
    if last_nudge is not None and (now - last_nudge) < timedelta(days=NUDGE_COOLDOWN_DAYS):
        return None

    score = compute_profile_completion_score(profile, contact_count)
    if score < MIN_COMPLETION_SCORE:
        return (
            "incomplete_profile",
            "Complete your safety profile",
            f"Your emergency profile is {score}% complete. Finish setup to help responders save your life.",
        )

    updated_at = _ensure_utc(profile.updated_at or profile.created_at)
    if updated_at is not None and (now - updated_at) >= timedelta(days=STALENESS_DAYS):
        return (
            "stale_profile",
            "Is your info up to date?",
            "It has been 90 days since your last check-in. Review your medications, allergies, and contacts.",
        )

    last_active = _ensure_utc(user.updated_at or user.created_at)
    if last_active is not None and (now - last_active) >= timedelta(days=INACTIVITY_DAYS):
        return (
            "inactive_reengagement",
            "Keep your Emergency ID ready",
            "You haven't checked Golden Hour in 30 days. Open the app to confirm your QR card is active.",
        )

    return None


async def evaluate_and_send_nudges(
    db: AsyncSession,
    *,
    now: datetime | None = None,
) -> dict[str, int]:
    ref_now = _ensure_utc(now) or datetime.now(timezone.utc)
    summary = {
        "evaluated": 0,
        "nudges_sent": 0,
        "incomplete_profile": 0,
        "stale_profile": 0,
        "inactive_reengagement": 0,
    }

    rows = (
        await db.execute(
            select(Profile, User).join(User, Profile.user_id == User.id)
        )
    ).all()

    counts_res = (
        await db.execute(
            select(EmergencyContact.user_id, func.count(EmergencyContact.id)).group_by(
                EmergencyContact.user_id
            )
        )
    ).all()
    contact_counts = {uid: cnt for uid, cnt in counts_res}

    for profile, user in rows:
        summary["evaluated"] += 1
        c_count = contact_counts.get(profile.user_id, 0)
        nudge = determine_nudge_reason(profile, user, c_count, now=ref_now)
        if nudge is None:
            continue

        reason, title, body = nudge
        if user.fcm_token:
            await send_enhanced_push(
                fcm_tokens=[user.fcm_token],
                title=title,
                body=body,
                category=CATEGORY_SAFETY_TIP,
                custom_data={
                    "type": INBOX_TYPE_PROFILE_NUDGE,
                    "reason": reason,
                    "route": "/profile/edit",
                },
            )

        await create_in_app_notification(
            db,
            user.id,
            notif_type=INBOX_TYPE_PROFILE_NUDGE,
            title=title,
            body=body,
            data={"reason": reason, "route": "/profile/edit"},
            tenant_id=getattr(user, "tenant_id", None),
        )

        profile.last_nudge_at = ref_now
        db.add(profile)

        summary["nudges_sent"] += 1
        summary[reason] += 1

    if summary["nudges_sent"] > 0:
        await db.commit()

    return summary


async def _run_daily_nudges_async() -> dict[str, int]:
    async with AsyncSessionLocal() as db:
        return await evaluate_and_send_nudges(db)


@celery_app.task(name="app.tasks.nudge_tasks.send_daily_profile_nudges")
def send_daily_profile_nudges() -> dict[str, int]:
    """Celery Beat daily task evaluating profile completeness, staleness, and inactivity nudges."""
    return asyncio.run(_run_daily_nudges_async())
