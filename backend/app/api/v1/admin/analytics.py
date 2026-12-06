"""
Admin Analytics Dashboard endpoints (Admin Panel Phase 6):
- GET /api/v1/admin/analytics/overview
- GET /api/v1/admin/analytics/sos-stats
- GET /api/v1/admin/analytics/user-stats
- GET /api/v1/admin/analytics/scan-heatmap
Caches aggregated, PII-free telemetry in Redis with a 5-minute (300s) TTL.
"""
from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
import json

from fastapi import APIRouter, Depends, Query
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.sos_event import SosEvent
from app.models.user import User
from app.schemas.admin_analytics import (
    AnalyticsOverviewResponse,
    DailyCountPoint,
    HeatmapPoint,
    ScanHeatmapResponse,
    SosStatsResponse,
    TopScannedQrItem,
    UserAnalyticsResponse,
)

router = APIRouter(prefix="/admin/analytics", tags=["Admin Analytics"])

ANALYTICS_CACHE_TTL_SECONDS = 300


async def get_redis_client():
    """Create an async Redis client or return None when Redis is unavailable."""
    settings = get_settings()
    try:
        import redis.asyncio as aioredis

        client = aioredis.from_url(
            settings.redis_url,
            decode_responses=True,
            socket_timeout=2,
            socket_connect_timeout=2,
        )
        await client.ping()
        return client
    except Exception:
        return None


async def _cache_get_json(cache_key: str) -> dict | None:
    client = await get_redis_client()
    if client is None:
        return None
    try:
        raw = await client.get(cache_key)
        await client.aclose()
        if raw:
            return json.loads(raw)
    except Exception:
        pass
    return None


async def _cache_set_json(
    cache_key: str,
    payload: dict,
    ttl_seconds: int = ANALYTICS_CACHE_TTL_SECONDS,
) -> None:
    client = await get_redis_client()
    if client is None:
        return
    try:
        await client.set(cache_key, json.dumps(payload), ex=ttl_seconds)
        await client.aclose()
    except Exception:
        pass


def _tenant_scope_key(current_admin: User) -> str:
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        return str(admin_tenant)
    return "global"


def _apply_tenant_filter(stmt, model, current_admin: User):
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        stmt = stmt.where(model.tenant_id == admin_tenant)
    return stmt.execution_options(bypass_tenant_filter=True)


def _zero_filled_series(
    rows: list[tuple[object, int]],
    start_day: date,
    days: int,
) -> list[DailyCountPoint]:
    counts: dict[str, int] = defaultdict(int)
    for raw_day, raw_cnt in rows:
        day_str = str(raw_day)[:10]
        counts[day_str] += int(raw_cnt or 0)

    series: list[DailyCountPoint] = []
    for offset in range(days):
        cur = (start_day + timedelta(days=offset)).isoformat()
        series.append(DailyCountPoint(date=cur, count=counts.get(cur, 0)))
    return series


@router.get("/overview", response_model=AnalyticsOverviewResponse)
async def get_analytics_overview(
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return high-level PII-free platform summary metrics (5-minute Redis cache)."""
    scope = _tenant_scope_key(current_admin)
    cache_key = f"admin:analytics:overview:{scope}"
    cached_payload = await _cache_get_json(cache_key)
    if cached_payload is not None:
        return AnalyticsOverviewResponse(**{**cached_payload, "cached": True})

    now = datetime.now(timezone.utc)
    today_start = datetime.combine(now.date(), time.min, tzinfo=timezone.utc)
    seven_days_ago = now - timedelta(days=7)
    thirty_days_ago = now - timedelta(days=30)

    total_users = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(User.id)).where(User.deleted_at.is_(None)),
                    User,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    active_users = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(User.id)).where(
                        User.deleted_at.is_(None), User.is_active.is_(True)
                    ),
                    User,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    new_7d = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(User.id)).where(
                        User.deleted_at.is_(None),
                        User.created_at >= seven_days_ago,
                    ),
                    User,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    sos_today = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(SosEvent.id)).where(
                        SosEvent.triggered_at >= today_start
                    ),
                    SosEvent,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    active_qrs = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(Profile.id)).where(
                        Profile.qr_uid.is_not(None), Profile.qr_is_active.is_(True)
                    ),
                    Profile,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    total_scans_30d = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(ScanEvent.id)).where(
                        ScanEvent.scanned_at >= thirty_days_ago
                    ),
                    ScanEvent,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )

    top_qr_stmt = _apply_tenant_filter(
        select(ScanEvent.qr_uid, func.count(ScanEvent.id).label("cnt"))
        .where(ScanEvent.scanned_at >= thirty_days_ago)
        .group_by(ScanEvent.qr_uid)
        .order_by(func.count(ScanEvent.id).desc())
        .limit(5),
        ScanEvent,
        current_admin,
    )
    top_qrs = [
        TopScannedQrItem(qr_uid=uid, scan_count=int(cnt or 0))
        for uid, cnt in (await db.execute(top_qr_stmt)).all()
    ]

    response = AnalyticsOverviewResponse(
        total_users=total_users,
        active_users=active_users,
        new_registrations_7d=new_7d,
        sos_today=sos_today,
        active_qrs=active_qrs,
        total_scans_30d=total_scans_30d,
        top_scanned_qrs=top_qrs,
        cached=False,
    )
    await _cache_set_json(cache_key, response.model_dump())
    return response


@router.get("/sos-stats", response_model=SosStatsResponse)
async def get_sos_stats(
    days: int = Query(30, ge=1, le=90),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return daily SOS trigger counts for the last N days."""
    scope = _tenant_scope_key(current_admin)
    cache_key = f"admin:analytics:sos:{scope}:{days}"
    cached_payload = await _cache_get_json(cache_key)
    if cached_payload is not None:
        return SosStatsResponse(**{**cached_payload, "cached": True})

    today = datetime.now(timezone.utc).date()
    start_day = today - timedelta(days=days - 1)
    start_dt = datetime.combine(start_day, time.min, tzinfo=timezone.utc)

    day_expr = func.date(SosEvent.triggered_at)
    stmt = _apply_tenant_filter(
        select(day_expr, func.count(SosEvent.id))
        .where(SosEvent.triggered_at >= start_dt)
        .group_by(day_expr)
        .order_by(day_expr.asc()),
        SosEvent,
        current_admin,
    )
    rows = (await db.execute(stmt)).all()
    series = _zero_filled_series(rows, start_day, days)
    total_sos = sum(pt.count for pt in series)

    response = SosStatsResponse(
        days=days,
        total_sos=total_sos,
        series=series,
        cached=False,
    )
    await _cache_set_json(cache_key, response.model_dump())
    return response


@router.get("/user-stats", response_model=UserAnalyticsResponse)
async def get_user_analytics(
    days: int = Query(30, ge=1, le=90),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return daily user registration trend and active user totals."""
    scope = _tenant_scope_key(current_admin)
    cache_key = f"admin:analytics:users:{scope}:{days}"
    cached_payload = await _cache_get_json(cache_key)
    if cached_payload is not None:
        return UserAnalyticsResponse(**{**cached_payload, "cached": True})

    today = datetime.now(timezone.utc).date()
    start_day = today - timedelta(days=days - 1)
    start_dt = datetime.combine(start_day, time.min, tzinfo=timezone.utc)

    total_users = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(User.id)).where(User.deleted_at.is_(None)),
                    User,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )
    active_users = int(
        (
            await db.execute(
                _apply_tenant_filter(
                    select(func.count(User.id)).where(
                        User.deleted_at.is_(None), User.is_active.is_(True)
                    ),
                    User,
                    current_admin,
                )
            )
        ).scalar()
        or 0
    )

    day_expr = func.date(User.created_at)
    reg_stmt = _apply_tenant_filter(
        select(day_expr, func.count(User.id))
        .where(User.deleted_at.is_(None), User.created_at >= start_dt)
        .group_by(day_expr)
        .order_by(day_expr.asc()),
        User,
        current_admin,
    )
    rows = (await db.execute(reg_stmt)).all()
    series = _zero_filled_series(rows, start_day, days)

    response = UserAnalyticsResponse(
        days=days,
        total_users=total_users,
        active_users=active_users,
        new_in_period=sum(pt.count for pt in series),
        series=series,
        cached=False,
    )
    await _cache_set_json(cache_key, response.model_dump())
    return response


@router.get("/scan-heatmap", response_model=ScanHeatmapResponse)
async def get_scan_heatmap(
    days: int = Query(30, ge=1, le=90),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Return privacy-rounded scan location coordinates aggregated by weight."""
    scope = _tenant_scope_key(current_admin)
    cache_key = f"admin:analytics:heatmap:{scope}:{days}"
    cached_payload = await _cache_get_json(cache_key)
    if cached_payload is not None:
        return ScanHeatmapResponse(**{**cached_payload, "cached": True})

    since = datetime.now(timezone.utc) - timedelta(days=days)
    stmt = _apply_tenant_filter(
        select(ScanEvent.latitude, ScanEvent.longitude, ScanEvent.location_area).where(
            ScanEvent.scanned_at >= since,
            ScanEvent.latitude.is_not(None),
            ScanEvent.longitude.is_not(None),
        ),
        ScanEvent,
        current_admin,
    )
    events = (await db.execute(stmt)).all()

    buckets: dict[tuple[float, float], tuple[int, str | None]] = {}
    for lat, lon, area in events:
        key = (round(float(lat), 3), round(float(lon), 3))
        prev_cnt, prev_area = buckets.get(key, (0, area))
        buckets[key] = (prev_cnt + 1, prev_area or area)

    points = [
        HeatmapPoint(
            latitude=lat_k,
            longitude=lon_k,
            weight=weight,
            location_area=area,
        )
        for (lat_k, lon_k), (weight, area) in buckets.items()
    ]

    response = ScanHeatmapResponse(
        days=days,
        total_points=len(points),
        points=points,
        cached=False,
    )
    await _cache_set_json(cache_key, response.model_dump())
    return response
