"""
Scheduled Nightly Admin Report Celery task (Phase 7).

Builds a 24-hour SOS & user growth CSV summary and delivers it via Resend
email when `settings.nightly_report_enabled` and `settings.nightly_report_email`
are configured.
"""
import asyncio
import base64
from datetime import datetime, timedelta, timezone
import logging

import httpx
from sqlalchemy import select

from app.api.v1.admin.reports import build_sos_dataframe
from app.config import get_settings
from app.database import AsyncSessionLocal
from app.models.scan_event import ScanEvent
from app.models.user import User
from app.tasks.celery_app import celery_app

logger = logging.getLogger(__name__)


async def dispatch_nightly_report_email(
    recipient: str,
    since: datetime,
    until: datetime,
    sos_count: int,
    new_users_count: int,
    csv_bytes: bytes,
) -> bool:
    settings = get_settings()
    if not recipient:
        return False

    date_label = until.date().isoformat()
    html_body = (
        f"<h2>Golden Hour — Nightly Operations Report ({date_label})</h2>"
        f"<p>Summary window: <strong>{since.isoformat()}</strong> to <strong>{until.isoformat()}</strong></p>"
        f"<ul>"
        f"<li><strong>Emergency QR Scans / SOS Events:</strong> {sos_count}</li>"
        f"<li><strong>New Registered Users:</strong> {new_users_count}</li>"
        f"</ul>"
        f"<p>The PII-safe CSV report is attached to this email.</p>"
    )

    encoded_csv = base64.b64encode(csv_bytes).decode("ascii")
    payload = {
        "from": settings.from_email,
        "to": [recipient],
        "subject": f"Golden Hour Nightly Report — {date_label}",
        "html": html_body,
        "attachments": [
            {
                "filename": f"golden_hour_nightly_sos_{date_label}.csv",
                "content": encoded_csv,
            }
        ],
    }

    async with httpx.AsyncClient() as client:
        resp = await client.post(
            "https://api.resend.com/emails",
            headers={
                "Authorization": f"Bearer {settings.resend_api_key}",
                "Content-Type": "application/json",
            },
            json=payload,
            timeout=15,
        )
    if resp.status_code in (200, 201):
        logger.info("Nightly admin report email sent to %s", recipient)
        return True
    logger.warning("Nightly admin report email failed: %s %s", resp.status_code, resp.text)
    return False


async def _run_nightly_report() -> dict:
    settings = get_settings()
    if not settings.nightly_report_enabled:
        return {"status": "skipped", "reason": "NIGHTLY_REPORT_ENABLED is false"}
    if not settings.nightly_report_email:
        return {"status": "skipped", "reason": "NIGHTLY_REPORT_EMAIL not configured"}

    until = datetime.now(timezone.utc)
    since = until - timedelta(days=1)

    async with AsyncSessionLocal() as session:
        events_res = await session.execute(
            select(ScanEvent)
            .where(ScanEvent.scanned_at >= since, ScanEvent.scanned_at <= until)
            .execution_options(bypass_tenant_filter=True)
        )
        events = list(events_res.scalars().all())

        users_res = await session.execute(
            select(User)
            .where(User.created_at >= since, User.created_at <= until)
            .execution_options(bypass_tenant_filter=True)
        )
        new_users = list(users_res.scalars().all())

    df = build_sos_dataframe(events)
    csv_bytes = df.to_csv(index=False).encode("utf-8")

    sent = await dispatch_nightly_report_email(
        recipient=settings.nightly_report_email,
        since=since,
        until=until,
        sos_count=len(events),
        new_users_count=len(new_users),
        csv_bytes=csv_bytes,
    )
    return {
        "status": "sent" if sent else "failed",
        "recipient": settings.nightly_report_email,
        "sos_count": len(events),
        "new_users_count": len(new_users),
    }


@celery_app.task(
    bind=True,
    max_retries=3,
    default_retry_delay=60,
    name="app.tasks.report_tasks.send_nightly_admin_report",
)
def send_nightly_admin_report(self) -> dict:
    """Celery Beat task generating and emailing the nightly CSV summary to admins."""
    try:
        return asyncio.run(_run_nightly_report())
    except Exception as exc:
        logger.error("Nightly report task failed: %s", exc)
        raise self.retry(exc=exc)

