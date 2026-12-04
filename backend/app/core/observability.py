"""
Observability helpers for Phase 8:
- Structured JSON log formatting (`StructuredJsonFormatter`, `configure_structured_logging`)
- Custom Sentry tags for admin endpoints & actions (`tag_admin_action`, `AdminObservabilityMiddleware`)
"""
from datetime import datetime, timezone
import json
import logging
from typing import Any

from fastapi import Request
import sentry_sdk
from starlette.middleware.base import BaseHTTPMiddleware

from app.middleware.tenant_middleware import get_current_tenant_id


class StructuredJsonFormatter(logging.Formatter):
    """Formats log records into structured single-line JSON payloads."""

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "timestamp": datetime.fromtimestamp(record.created, tz=timezone.utc).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "module": record.module,
            "line": record.lineno,
        }
        tenant_id = get_current_tenant_id()
        if tenant_id is not None:
            payload["tenant_id"] = str(tenant_id)
        for extra_key in ("admin_action", "admin_area", "admin_role", "http_method", "path", "status_code"):
            val = getattr(record, extra_key, None)
            if val is not None:
                payload[extra_key] = val
        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)
        return json.dumps(payload, default=str)


def configure_structured_logging(level: int = logging.INFO) -> logging.Logger:
    """Installs `StructuredJsonFormatter` on the root logger without duplicate handlers."""
    root = logging.getLogger()
    root.setLevel(level)
    formatter = StructuredJsonFormatter()

    if root.handlers:
        for handler in root.handlers:
            handler.setFormatter(formatter)
    else:
        stream_handler = logging.StreamHandler()
        stream_handler.setFormatter(formatter)
        root.addHandler(stream_handler)

    return root


def infer_admin_area(path: str) -> str:
    if "/admin/tenants" in path:
        return "tenants"
    if "/admin/reports" in path:
        return "reports"
    if "/admin/forum" in path:
        return "forum"
    return "admin"


def tag_admin_action(
    action: str,
    *,
    area: str = "admin",
    actor_id: str | None = None,
    actor_role: str | None = None,
    tenant_id: str | None = None,
) -> None:
    """Attaches custom Sentry tags for filtering admin operational events."""
    sentry_sdk.set_tag("admin.action", action)
    sentry_sdk.set_tag("admin.area", area)
    if actor_role:
        sentry_sdk.set_tag("admin.actor_role", actor_role)
    if actor_id:
        sentry_sdk.set_tag("admin.actor_id", actor_id)
    effective_tenant = tenant_id or (
        str(get_current_tenant_id()) if get_current_tenant_id() is not None else None
    )
    if effective_tenant:
        sentry_sdk.set_tag("tenant.id", effective_tenant)


class AdminObservabilityMiddleware(BaseHTTPMiddleware):
    """
    Tags `/api/v1/admin/*` requests in Sentry (`admin.area`, `admin.endpoint`, `admin.method`)
    and emits structured JSON audit logs.
    """

    async def dispatch(self, request: Request, call_next):
        path = request.url.path
        if "/admin/" in path:
            area = infer_admin_area(path)
            tag_admin_action(
                action=f"{request.method.lower()}_{area}",
                area=area,
            )
            sentry_sdk.set_tag("admin.endpoint", path)
            sentry_sdk.set_tag("admin.method", request.method)

        response = await call_next(request)

        if "/admin/" in path:
            logging.getLogger("golden_hour.admin").info(
                "Admin operation completed",
                extra={
                    "admin_action": f"{request.method.lower()}_{infer_admin_area(path)}",
                    "admin_area": infer_admin_area(path),
                    "http_method": request.method,
                    "path": path,
                    "status_code": response.status_code,
                },
            )
        return response

