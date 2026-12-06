"""
Incident & Safety History Timeline service (Phase 14).
Merges events from profiles, documents, scan_events, sos_events, and
medication_reminders in descending chronological order with pagination.
"""
from datetime import datetime, timezone
import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.document import Document
from app.models.medication_reminder import MedicationReminder
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.sos_event import SosEvent
from app.schemas.timeline import (
    TimelineEventSchema,
    TimelineEventType,
    TimelineResponse,
)


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


async def get_user_timeline(
    db: AsyncSession,
    user_id: uuid.UUID,
    *,
    page: int = 1,
    per_page: int = 20,
    event_type: TimelineEventType | None = None,
) -> TimelineResponse:
    events: list[TimelineEventSchema] = []

    # 1. Profile updates (and fallback medication summary if no reminders exist)
    prof_res = await db.execute(select(Profile).where(Profile.user_id == user_id))
    profiles = list(prof_res.scalars().all())
    for prof in profiles:
        updated_ts = _ensure_utc(prof.updated_at or prof.created_at)
        events.append(
            TimelineEventSchema(
                id=f"profile:{prof.id}",
                event_type=TimelineEventType.PROFILE_UPDATE,
                title="Emergency Profile Updated",
                description=(
                    f"Blood group: {prof.blood_group or 'Not set'} • "
                    f"Wizard {'completed' if prof.wizard_completed else 'in progress'}"
                ),
                timestamp=updated_ts,
                source_id=str(prof.id),
                metadata={
                    "blood_group": prof.blood_group or "Not set",
                    "allergies_count": len(prof.allergies or []),
                    "conditions_count": len(prof.chronic_conditions or []),
                    "medications_count": len(prof.medications or []),
                },
            )
        )

    # 2. Uploaded medical documents
    doc_res = await db.execute(select(Document).where(Document.user_id == user_id))
    for doc in doc_res.scalars().all():
        events.append(
            TimelineEventSchema(
                id=f"doc:{doc.id}",
                event_type=TimelineEventType.DOCUMENT_UPLOAD,
                title=f"Document Uploaded: {doc.file_name}",
                description=f"Category: {doc.file_type.replace('_', ' ').title()}",
                timestamp=_ensure_utc(doc.uploaded_at),
                source_id=str(doc.id),
                metadata={
                    "file_name": doc.file_name,
                    "file_type": doc.file_type,
                    "mime_type": doc.mime_type,
                    "file_size_bytes": doc.file_size_bytes,
                },
            )
        )

    # 3. Emergency QR Scan events
    scan_res = await db.execute(select(ScanEvent).where(ScanEvent.user_id == user_id))
    for scan in scan_res.scalars().all():
        responder = scan.responder_name or "Unknown Responder"
        area = scan.location_area or "Location unavailable"
        events.append(
            TimelineEventSchema(
                id=f"scan:{scan.id}",
                event_type=TimelineEventType.QR_SCAN,
                title=(
                    "Emergency QR Scanned (False Alarm)"
                    if scan.is_false_alarm
                    else "Emergency QR Scanned"
                ),
                description=f"Scanned by {responder} • {area}",
                timestamp=_ensure_utc(scan.scanned_at),
                source_id=str(scan.id),
                metadata={
                    "qr_uid": scan.qr_uid,
                    "responder_name": responder,
                    "responder_hospital": scan.responder_hospital or "N/A",
                    "location_area": area,
                    "is_false_alarm": scan.is_false_alarm,
                    "google_maps_url": scan.google_maps_url or "",
                },
            )
        )

    # 4. SOS Panic Triggers
    sos_res = await db.execute(select(SosEvent).where(SosEvent.user_id == user_id))
    for sos in sos_res.scalars().all():
        events.append(
            TimelineEventSchema(
                id=f"sos:{sos.id}",
                event_type=TimelineEventType.SOS_TRIGGER,
                title=f"SOS Panic Alert ({sos.status.title()})",
                description=(
                    f"Location recorded ({sos.lat:.4f}, {sos.lon:.4f})"
                    if sos.lat is not None and sos.lon is not None
                    else "Emergency contacts alerted"
                ),
                timestamp=_ensure_utc(sos.triggered_at),
                source_id=str(sos.id),
                metadata={
                    "status": sos.status,
                    "battery_percent": sos.battery_percent,
                    "maps_url": sos.maps_url or "",
                },
            )
        )

    # 5. Medication Changes (from MedicationReminder schedules)
    rem_res = await db.execute(
        select(MedicationReminder).where(MedicationReminder.user_id == user_id)
    )
    reminders = list(rem_res.scalars().all())
    for rem in reminders:
        events.append(
            TimelineEventSchema(
                id=f"med:{rem.id}",
                event_type=TimelineEventType.MEDICATION_CHANGE,
                title=f"Medication Schedule: {rem.medication_name}",
                description=(
                    f"Dosage: {rem.dosage or 'Standard'} • "
                    f"Times: {', '.join(rem.times or [])}"
                ),
                timestamp=_ensure_utc(rem.updated_at or rem.created_at),
                source_id=str(rem.id),
                metadata={
                    "medication_name": rem.medication_name,
                    "dosage": rem.dosage or "Standard",
                    "times": rem.times,
                    "is_active": rem.is_active,
                },
            )
        )

    if not reminders:
        for prof in profiles:
            meds = prof.medications or []
            if meds:
                med_names = ", ".join(
                    str(m.get("name", "")) for m in meds if isinstance(m, dict) and m.get("name")
                )
                if med_names:
                    events.append(
                        TimelineEventSchema(
                            id=f"profmed:{prof.id}",
                            event_type=TimelineEventType.MEDICATION_CHANGE,
                            title="Active Medications Updated",
                            description=med_names,
                            timestamp=_ensure_utc(prof.updated_at or prof.created_at),
                            source_id=str(prof.id),
                            metadata={"medications": meds},
                        )
                    )

    if event_type is not None:
        events = [e for e in events if e.event_type == event_type]

    events.sort(key=lambda e: e.timestamp, reverse=True)

    total = len(events)
    offset = (page - 1) * per_page
    paged_items = events[offset : offset + per_page]

    return TimelineResponse(
        items=paged_items,
        total=total,
        page=page,
        per_page=per_page,
        has_more=(offset + len(paged_items)) < total,
    )
