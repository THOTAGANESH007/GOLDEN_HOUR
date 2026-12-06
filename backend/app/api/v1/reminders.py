"""
Medication Reminders API endpoints (Phase 11):
- GET    /api/v1/reminders          — list active/inactive reminders for current user
- POST   /api/v1/reminders          — create medication reminder
- PUT    /api/v1/reminders/{id}     — update reminder schedule or active state
- DELETE /api/v1/reminders/{id}     — delete reminder
- POST   /api/v1/reminders/{id}/log — record medication adherence event (taken/snoozed/skipped)
"""
from datetime import datetime, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.medication_reminder import MedicationReminder, MedicationReminderLog
from app.models.user import User
from app.schemas.reminder import (
    MedicationLogCreate,
    MedicationLogResponse,
    MedicationReminderCreate,
    MedicationReminderResponse,
    MedicationReminderUpdate,
)

router = APIRouter(prefix="/reminders", tags=["Medication Reminders"])


async def _get_owned_reminder(
    db: AsyncSession,
    reminder_id: uuid.UUID,
    user_id: uuid.UUID,
) -> MedicationReminder:
    result = await db.execute(
        select(MedicationReminder).where(
            MedicationReminder.id == reminder_id,
            MedicationReminder.user_id == user_id,
        )
    )
    reminder = result.scalar_one_or_none()
    if not reminder:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Medication reminder not found",
        )
    return reminder


@router.get("", response_model=list[MedicationReminderResponse])
async def list_reminders(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(MedicationReminder)
        .where(MedicationReminder.user_id == current_user.id)
        .order_by(MedicationReminder.created_at.desc())
    )
    return list(result.scalars().all())


@router.post(
    "",
    response_model=MedicationReminderResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_reminder(
    body: MedicationReminderCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    now = datetime.now(timezone.utc)
    reminder = MedicationReminder(
        id=uuid.uuid4(),
        tenant_id=current_user.tenant_id,
        user_id=current_user.id,
        medication_name=body.medication_name,
        dosage=body.dosage.strip() if body.dosage else None,
        times=body.times,
        days=body.days,
        snooze_minutes=body.snooze_minutes,
        is_active=body.is_active,
        created_at=now,
        updated_at=now,
    )
    db.add(reminder)
    await db.commit()
    return MedicationReminderResponse(
        id=reminder.id,
        user_id=reminder.user_id,
        medication_name=reminder.medication_name,
        dosage=reminder.dosage,
        times=list(reminder.times),
        days=list(reminder.days),
        snooze_minutes=reminder.snooze_minutes,
        is_active=reminder.is_active,
        created_at=reminder.created_at,
        updated_at=reminder.updated_at,
        logs=[],
    )


@router.put("/{reminder_id}", response_model=MedicationReminderResponse)
async def update_reminder(
    reminder_id: uuid.UUID,
    body: MedicationReminderUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    reminder = await _get_owned_reminder(db, reminder_id, current_user.id)

    if body.medication_name is not None:
        reminder.medication_name = body.medication_name
    if body.dosage is not None:
        reminder.dosage = body.dosage.strip() or None
    if body.times is not None:
        reminder.times = body.times
    if body.days is not None:
        reminder.days = body.days
    if body.snooze_minutes is not None:
        reminder.snooze_minutes = body.snooze_minutes
    if body.is_active is not None:
        reminder.is_active = body.is_active
    reminder.updated_at = datetime.now(timezone.utc)

    db.add(reminder)
    await db.commit()
    return reminder


@router.delete("/{reminder_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_reminder(
    reminder_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    reminder = await _get_owned_reminder(db, reminder_id, current_user.id)
    await db.delete(reminder)
    await db.commit()
    return None


@router.post(
    "/{reminder_id}/log",
    response_model=MedicationLogResponse,
    status_code=status.HTTP_201_CREATED,
)
async def log_medication_adherence(
    reminder_id: uuid.UUID,
    body: MedicationLogCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    reminder = await _get_owned_reminder(db, reminder_id, current_user.id)
    taken_at = body.taken_at or datetime.now(timezone.utc)
    log_entry = MedicationReminderLog(
        id=uuid.uuid4(),
        reminder_id=reminder.id,
        user_id=current_user.id,
        status=body.status,
        scheduled_time=body.scheduled_time,
        taken_at=taken_at,
        notes=body.notes.strip() if body.notes else None,
    )
    db.add(log_entry)
    await db.commit()
    return log_entry
