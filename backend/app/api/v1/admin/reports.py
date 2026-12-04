"""
Admin Reporting & Export endpoints (Phase 7):
- GET /api/v1/admin/reports/sos?format=csv|xlsx&start=&end=
- GET /api/v1/admin/reports/response-times?format=csv|xlsx&start=&end=
- GET /api/v1/admin/reports/users?format=csv|xlsx&start=&end=
- GET /api/v1/admin/reports/devices?format=csv|xlsx&start=&end=
"""
from collections import defaultdict
from datetime import datetime, time, timezone
from io import BytesIO
from typing import Literal

import pandas as pd
from fastapi import APIRouter, Depends, HTTPException, Query, status
from fastapi.responses import StreamingResponse
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.auth_middleware import get_current_user
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.models.wearable_device import WearableDevice

router = APIRouter(prefix="/admin/reports", tags=["Admin Reports"])

ADMIN_ROLES = {"admin", "super_admin", "tenant_admin"}
ExportFormat = Literal["csv", "xlsx"]


async def require_admin(current_user: User = Depends(get_current_user)) -> User:
    role = (getattr(current_user, "role", "user") or "user").lower()
    if role not in ADMIN_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin privileges required to export reports",
        )
    return current_user


def parse_date_range(
    start: str | None,
    end: str | None,
) -> tuple[datetime | None, datetime | None]:
    """Parses optional ISO date/datetime bounds into UTC datetimes."""
    start_dt: datetime | None = None
    end_dt: datetime | None = None

    if start and start.strip():
        raw = start.strip()
        try:
            parsed = datetime.fromisoformat(raw.replace("Z", "+00:00"))
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Invalid start date: {raw}",
            ) from exc
        if len(raw) == 10:
            parsed = datetime.combine(parsed.date(), time.min, tzinfo=timezone.utc)
        elif parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=timezone.utc)
        start_dt = parsed.astimezone(timezone.utc)

    if end and end.strip():
        raw = end.strip()
        try:
            parsed = datetime.fromisoformat(raw.replace("Z", "+00:00"))
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Invalid end date: {raw}",
            ) from exc
        if len(raw) == 10:
            parsed = datetime.combine(parsed.date(), time.max, tzinfo=timezone.utc)
        elif parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=timezone.utc)
        end_dt = parsed.astimezone(timezone.utc)

    if start_dt and end_dt and start_dt > end_dt:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="start date must be earlier than end date",
        )

    return start_dt, end_dt


def _ensure_utc(dt: datetime) -> datetime:
    return dt.replace(tzinfo=timezone.utc) if dt.tzinfo is None else dt.astimezone(timezone.utc)


def build_sos_dataframe(events: list[ScanEvent]) -> pd.DataFrame:
    """
    Converts ScanEvent rows into a PII-free DataFrame suitable for spreadsheet export.
    Excludes direct phone/email/name PII and exact GPS coordinates.
    """
    columns = [
        "event_id",
        "qr_uid",
        "scanned_at",
        "device_type",
        "location_area",
        "sms_sent",
        "whatsapp_sent",
        "fcm_sent",
        "email_sent",
        "notification_suppressed",
        "is_false_alarm",
    ]
    rows = [
        {
            "event_id": str(ev.id),
            "qr_uid": ev.qr_uid,
            "scanned_at": _ensure_utc(ev.scanned_at).isoformat(),
            "device_type": ev.device_type or "unknown",
            "location_area": ev.location_area or "Unknown Area",
            "sms_sent": bool(ev.sms_sent),
            "whatsapp_sent": bool(ev.whatsapp_sent),
            "fcm_sent": bool(ev.fcm_sent),
            "email_sent": bool(ev.email_sent),
            "notification_suppressed": bool(ev.notification_suppressed),
            "is_false_alarm": bool(ev.is_false_alarm),
        }
        for ev in events
    ]
    return pd.DataFrame(rows, columns=columns)


def build_response_times_dataframe(events: list[ScanEvent]) -> pd.DataFrame:
    columns = [
        "event_id",
        "qr_uid",
        "scanned_at",
        "device_type",
        "channels_dispatched_count",
        "notification_suppressed",
        "is_false_alarm",
        "response_tier",
    ]
    rows = []
    for ev in events:
        channels = sum(
            1
            for flag in (ev.sms_sent, ev.whatsapp_sent, ev.fcm_sent, ev.email_sent)
            if flag
        )
        if ev.notification_suppressed:
            tier = "suppressed"
        elif ev.sms_sent or ev.whatsapp_sent or ev.fcm_sent:
            tier = "immediate"
        elif ev.email_sent:
            tier = "fallback"
        else:
            tier = "unacknowledged"

        rows.append(
            {
                "event_id": str(ev.id),
                "qr_uid": ev.qr_uid,
                "scanned_at": _ensure_utc(ev.scanned_at).isoformat(),
                "device_type": ev.device_type or "unknown",
                "channels_dispatched_count": channels,
                "notification_suppressed": bool(ev.notification_suppressed),
                "is_false_alarm": bool(ev.is_false_alarm),
                "response_tier": tier,
            }
        )
    return pd.DataFrame(rows, columns=columns)


def build_users_dataframe(users: list[User]) -> pd.DataFrame:
    """Aggregates daily user growth metrics without exposing user PII."""
    columns = ["date", "new_users", "consented_users", "cumulative_users"]
    if not users:
        return pd.DataFrame([], columns=columns)

    by_day: dict[str, dict[str, int]] = defaultdict(
        lambda: {"new_users": 0, "consented_users": 0}
    )
    for user in users:
        day_str = _ensure_utc(user.created_at).date().isoformat()
        by_day[day_str]["new_users"] += 1
        if getattr(user, "consent_given", False):
            by_day[day_str]["consented_users"] += 1

    rows = []
    cumulative = 0
    for day_str in sorted(by_day.keys()):
        counts = by_day[day_str]
        cumulative += counts["new_users"]
        rows.append(
            {
                "date": day_str,
                "new_users": counts["new_users"],
                "consented_users": counts["consented_users"],
                "cumulative_users": cumulative,
            }
        )
    return pd.DataFrame(rows, columns=columns)


def build_devices_dataframe(
    wearables: list[WearableDevice],
    events: list[ScanEvent],
) -> pd.DataFrame:
    columns = ["category", "platform", "active_count", "total_count"]
    agg: dict[tuple[str, str], dict[str, int]] = defaultdict(
        lambda: {"active_count": 0, "total_count": 0}
    )

    for w in wearables:
        key = ("wearable", (w.platform or "wear_os").lower())
        agg[key]["total_count"] += 1
        if getattr(w, "is_active", False):
            agg[key]["active_count"] += 1

    for ev in events:
        key = ("scanner", (ev.device_type or "unknown").lower())
        agg[key]["total_count"] += 1
        agg[key]["active_count"] += 1

    rows = [
        {
            "category": category,
            "platform": platform,
            "active_count": counts["active_count"],
            "total_count": counts["total_count"],
        }
        for (category, platform), counts in sorted(agg.items())
    ]
    return pd.DataFrame(rows, columns=columns)


def dataframe_to_streaming_response(
    df: pd.DataFrame,
    export_format: str,
    filename_stem: str,
) -> StreamingResponse:
    fmt = export_format.lower().strip()
    if fmt == "csv":
        csv_bytes = df.to_csv(index=False).encode("utf-8")
        return StreamingResponse(
            BytesIO(csv_bytes),
            media_type="text/csv; charset=utf-8",
            headers={
                "Content-Disposition": f'attachment; filename="{filename_stem}.csv"'
            },
        )
    if fmt == "xlsx":
        buffer = BytesIO()
        with pd.ExcelWriter(buffer, engine="openpyxl") as writer:
            df.to_excel(writer, index=False, sheet_name="Report")
        buffer.seek(0)
        return StreamingResponse(
            buffer,
            media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            headers={
                "Content-Disposition": f'attachment; filename="{filename_stem}.xlsx"'
            },
        )

    raise HTTPException(
        status_code=status.HTTP_400_BAD_REQUEST,
        detail="Unsupported format. Use 'csv' or 'xlsx'.",
    )


async def _fetch_scan_events(
    db: AsyncSession,
    start_dt: datetime | None,
    end_dt: datetime | None,
) -> list[ScanEvent]:
    stmt = select(ScanEvent).order_by(ScanEvent.scanned_at.desc())
    if start_dt is not None:
        stmt = stmt.where(ScanEvent.scanned_at >= start_dt)
    if end_dt is not None:
        stmt = stmt.where(ScanEvent.scanned_at <= end_dt)
    res = await db.execute(stmt)
    events = list(res.scalars().all())
    # Defensive Python-side date filter ensures mocked unit tests behave identically
    filtered = []
    for ev in events:
        ts = _ensure_utc(ev.scanned_at)
        if start_dt is not None and ts < start_dt:
            continue
        if end_dt is not None and ts > end_dt:
            continue
        filtered.append(ev)
    return filtered


@router.get("/sos")
async def export_sos_report(
    format: ExportFormat = Query("csv"),
    start: str | None = Query(None),
    end: str | None = Query(None),
    admin: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """Export SOS emergency QR scan events in CSV or XLSX."""
    start_dt, end_dt = parse_date_range(start, end)
    events = await _fetch_scan_events(db, start_dt, end_dt)
    df = build_sos_dataframe(events)
    return dataframe_to_streaming_response(df, format, "golden_hour_sos_report")


@router.get("/response-times")
async def export_response_times_report(
    format: ExportFormat = Query("xlsx"),
    start: str | None = Query(None),
    end: str | None = Query(None),
    admin: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """Export emergency notification dispatch & response time analysis."""
    start_dt, end_dt = parse_date_range(start, end)
    events = await _fetch_scan_events(db, start_dt, end_dt)
    df = build_response_times_dataframe(events)
    return dataframe_to_streaming_response(
        df, format, "golden_hour_response_times"
    )


@router.get("/users")
async def export_users_report(
    format: ExportFormat = Query("csv"),
    start: str | None = Query(None),
    end: str | None = Query(None),
    admin: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """Export anonymized daily user growth cohort statistics."""
    start_dt, end_dt = parse_date_range(start, end)
    stmt = select(User).order_by(User.created_at.asc())
    if start_dt is not None:
        stmt = stmt.where(User.created_at >= start_dt)
    if end_dt is not None:
        stmt = stmt.where(User.created_at <= end_dt)
    res = await db.execute(stmt)
    users = [
        u
        for u in res.scalars().all()
        if (start_dt is None or _ensure_utc(u.created_at) >= start_dt)
        and (end_dt is None or _ensure_utc(u.created_at) <= end_dt)
    ]
    df = build_users_dataframe(users)
    return dataframe_to_streaming_response(df, format, "golden_hour_user_growth")


@router.get("/devices")
async def export_devices_report(
    format: ExportFormat = Query("csv"),
    start: str | None = Query(None),
    end: str | None = Query(None),
    admin: User = Depends(require_admin),
    db: AsyncSession = Depends(get_db),
):
    """Export wearable device & scanner OS/platform distribution statistics."""
    start_dt, end_dt = parse_date_range(start, end)
    w_stmt = select(WearableDevice)
    if start_dt is not None:
        w_stmt = w_stmt.where(WearableDevice.registered_at >= start_dt)
    if end_dt is not None:
        w_stmt = w_stmt.where(WearableDevice.registered_at <= end_dt)
    w_res = await db.execute(w_stmt)
    wearables = [
        w
        for w in w_res.scalars().all()
        if (start_dt is None or _ensure_utc(w.registered_at) >= start_dt)
        and (end_dt is None or _ensure_utc(w.registered_at) <= end_dt)
    ]
    events = await _fetch_scan_events(db, start_dt, end_dt)
    df = build_devices_dataframe(wearables, events)
    return dataframe_to_streaming_response(df, format, "golden_hour_device_stats")

