"""
Audit logging service for all administrative operations (Admin Panel Phase 8).
"""
from datetime import datetime, timezone
from typing import Any
import uuid

from fastapi import Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.admin_audit import AdminAuditLog
from app.models.user import User


def extract_request_metadata(request: Request | None) -> tuple[str | None, str | None]:
    if request is None:
        return None, None
    ip_addr = request.client.host if request.client else None
    user_agent = request.headers.get("user-agent")
    return ip_addr, user_agent


async def log_action(
    db: AsyncSession,
    user_id: uuid.UUID | None,
    action: str,
    resource: str,
    details: dict[str, Any] | None = None,
    *,
    resource_id: str | None = None,
    admin_email: str | None = None,
    ip_address: str | None = None,
    user_agent: str | None = None,
    request: Request | None = None,
    commit: bool = False,
) -> AdminAuditLog:
    """
    Append an immutable AdminAuditLog entry to the SQLAlchemy session.
    """
    if request is not None:
        req_ip, req_ua = extract_request_metadata(request)
        ip_address = ip_address or req_ip
        user_agent = user_agent or req_ua

    entry = AdminAuditLog(
        id=uuid.uuid4(),
        admin_id=user_id,
        admin_email=admin_email,
        action=action,
        resource_type=resource,
        resource_id=resource_id,
        details=details or {},
        ip_address=ip_address,
        user_agent=user_agent,
        created_at=datetime.now(timezone.utc),
    )
    db.add(entry)
    if commit:
        await db.commit()
    return entry


async def record_admin_action(
    db: AsyncSession,
    admin_user: User | None,
    action: str,
    resource: str,
    details: dict[str, Any] | None = None,
    *,
    resource_id: str | None = None,
    request: Request | None = None,
    commit: bool = False,
) -> AdminAuditLog:
    """Convenience wrapper extracting admin id and email from User model."""
    return await log_action(
        db=db,
        user_id=getattr(admin_user, "id", None),
        action=action,
        resource=resource,
        details=details,
        resource_id=resource_id,
        admin_email=getattr(admin_user, "email", None),
        request=request,
        commit=commit,
    )
