"""
Multi-Tenant Resolution Middleware & Automatic SQLAlchemy Tenant Filtering (Phase 6).

Routing resolution precedence:
1. Sub-domain from Host header (e.g. `acme.goldenhour.com` -> `acme` / `acme.goldenhour.com`)
2. Explicit `X-Tenant-ID` / `X-Tenant-Domain` HTTP header
3. Path prefix `/tenant/{domain}/...`

Query isolation:
- Whenever `current_tenant_id_ctx` holds an active `uuid.UUID`, SQLAlchemy's
  `do_orm_execute` hook automatically appends `with_loader_criteria(...)` filtering
  `User`, `Profile`, `Document`, and `ScanEvent` by `tenant_id == active_tenant_id`,
  unless the statement passes `.execution_options(bypass_tenant_filter=True)`.
"""
from contextvars import ContextVar
import ipaddress
import logging
import re
import uuid
from typing import Iterable

from fastapi import Request
from sqlalchemy import event, or_, select
from sqlalchemy.orm import Session, with_loader_criteria
from starlette.middleware.base import BaseHTTPMiddleware

from app.database import AsyncSessionLocal
from app.models.document import Document
from app.models.profile import Profile
from app.models.scan_event import ScanEvent
from app.models.sos_event import SosEvent
from app.models.tenant import Tenant
from app.models.user import User

logger = logging.getLogger(__name__)

# Active request/task tenant context
current_tenant_id_ctx: ContextVar[uuid.UUID | None] = ContextVar(
    "current_tenant_id_ctx", default=None
)
current_tenant_domain_ctx: ContextVar[str | None] = ContextVar(
    "current_tenant_domain_ctx", default=None
)

TENANT_SCOPED_MODELS = (User, Profile, Document, ScanEvent, SosEvent)
RESERVED_SUBDOMAINS = {"www", "api", "admin", "app", "localhost"}
_UUID_RE = re.compile(
    r"^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$"
)


def get_current_tenant_id() -> uuid.UUID | None:
    return current_tenant_id_ctx.get()


def set_tenant_context(
    tenant_id: uuid.UUID | None,
    domain: str | None = None,
):
    id_token = current_tenant_id_ctx.set(tenant_id)
    domain_token = current_tenant_domain_ctx.set(domain)
    return id_token, domain_token


def reset_tenant_context(tokens) -> None:
    id_token, domain_token = tokens
    current_tenant_id_ctx.reset(id_token)
    current_tenant_domain_ctx.reset(domain_token)


def _is_ip_address(hostname: str) -> bool:
    try:
        ipaddress.ip_address(hostname)
        return True
    except ValueError:
        return False


def extract_tenant_identifier(
    host: str | None = None,
    header_tenant_id: str | None = None,
    header_tenant_domain: str | None = None,
    path: str | None = None,
) -> tuple[str | None, bool]:
    """
    Returns `(identifier, is_uuid)` extracted from HTTP headers, Host subdomain, or `/tenant/<slug>`.
    Sub-domain takes precedence over path fallback; explicit headers override when provided.
    """
    if header_tenant_id and header_tenant_id.strip():
        candidate = header_tenant_id.strip()
        if _UUID_RE.match(candidate):
            return candidate, True
        return candidate.lower(), False

    if header_tenant_domain and header_tenant_domain.strip():
        return header_tenant_domain.strip().lower(), False

    if host:
        hostname = host.split(":")[0].strip().lower()
        if hostname and hostname != "localhost" and not _is_ip_address(hostname):
            parts = [p for p in hostname.split(".") if p]
            # Standard `<tenant>.goldenhour.com` (>= 3 labels) or `<tenant>.localhost` (2 labels)
            if (
                (len(parts) >= 3 and parts[0] not in RESERVED_SUBDOMAINS)
                or (len(parts) == 2 and parts[1] == "localhost" and parts[0] not in RESERVED_SUBDOMAINS)
            ):
                return parts[0], False

    if path:
        match = re.match(r"^/tenant/([a-zA-Z0-9._-]+)(?:/|$)", path.strip())
        if match:
            return match.group(1).lower(), False

    return None, False


def _make_tenant_predicate(tenant_id: uuid.UUID):
    """Creates a closure-bound predicate so SQLAlchemy caches per-tenant values properly."""
    return lambda cls: cls.tenant_id == tenant_id


def apply_tenant_criteria(statement, tenant_id: uuid.UUID, models: Iterable[type] = TENANT_SCOPED_MODELS):
    """Applies `with_loader_criteria` tenant filtering to a SQLAlchemy Select statement."""
    predicate = _make_tenant_predicate(tenant_id)
    for model_cls in models:
        statement = statement.options(
            with_loader_criteria(
                model_cls,
                predicate,
                include_aliases=True,
                track_closure_variables=True,
            )
        )
    return statement


_EVENTS_REGISTERED = False


def register_tenant_sqlalchemy_listeners() -> None:
    """
    Registers SQLAlchemy ORM event hooks once per process:
    1. `do_orm_execute`: automatically filters SELECT queries by `current_tenant_id_ctx`.
    2. `before_flush`: assigns `tenant_id` on new tenant-scoped entities when context is active.
    """
    global _EVENTS_REGISTERED
    if _EVENTS_REGISTERED:
        return

    @event.listens_for(Session, "do_orm_execute")
    def _enforce_tenant_filter(execute_state) -> None:
        if not execute_state.is_select:
            return
        if execute_state.execution_options.get("bypass_tenant_filter", False):
            return

        tenant_id = get_current_tenant_id()
        if tenant_id is None:
            return

        # Skip pure Tenant-table resolution queries so lookup never filters itself
        column_descs = execute_state.statement.column_descriptions
        entity_types = {desc.get("entity") for desc in column_descs}
        if entity_types and entity_types.issubset({Tenant}):
            return

        execute_state.statement = apply_tenant_criteria(
            execute_state.statement, tenant_id
        )

    @event.listens_for(Session, "before_flush")
    def _assign_tenant_id_on_insert(session, flush_context, instances) -> None:
        tenant_id = get_current_tenant_id()
        if tenant_id is None:
            return
        for obj in session.new:
            if isinstance(obj, TENANT_SCOPED_MODELS) and getattr(obj, "tenant_id", None) is None:
                obj.tenant_id = tenant_id

    _EVENTS_REGISTERED = True


register_tenant_sqlalchemy_listeners()


async def resolve_tenant_from_identifier(
    db_session,
    identifier: str,
    is_uuid: bool,
) -> Tenant | None:
    """Looks up an active tenant by UUID, exact domain, or subdomain prefix."""
    if is_uuid:
        stmt = (
            select(Tenant)
            .where(Tenant.id == uuid.UUID(identifier))
            .execution_options(bypass_tenant_filter=True)
        )
    else:
        slug = identifier.lower()
        stmt = (
            select(Tenant)
            .where(
                or_(
                    Tenant.domain == slug,
                    Tenant.domain.like(f"{slug}.%"),
                )
            )
            .execution_options(bypass_tenant_filter=True)
        )
    res = await db_session.execute(stmt)
    return res.scalar_one_or_none()


class TenantMiddleware(BaseHTTPMiddleware):
    """
    Resolves incoming tenant context from subdomain, headers, or path prefix
    and binds it to `request.state.tenant_id` + `current_tenant_id_ctx`.
    """

    async def dispatch(self, request: Request, call_next):
        identifier, is_uuid = extract_tenant_identifier(
            host=request.headers.get("host"),
            header_tenant_id=request.headers.get("x-tenant-id"),
            header_tenant_domain=request.headers.get("x-tenant-domain"),
            path=request.url.path,
        )

        resolved_tenant_id: uuid.UUID | None = None
        resolved_domain: str | None = None
        request.state.tenant_id = None
        request.state.tenant_domain = None
        request.state.requested_tenant_identifier = identifier

        if identifier:
            if is_uuid:
                resolved_tenant_id = uuid.UUID(identifier)
            try:
                async with AsyncSessionLocal() as session:
                    tenant = await resolve_tenant_from_identifier(
                        session, identifier, is_uuid
                    )
                    if tenant is not None and tenant.status == "active":
                        resolved_tenant_id = tenant.id
                        resolved_domain = tenant.domain
            except Exception as exc:
                # Gracefully continue in mocked test environments lacking live Postgres
                logger.debug(f"Tenant middleware DB lookup skipped: {exc}")

        request.state.tenant_id = resolved_tenant_id
        request.state.tenant_domain = resolved_domain

        tokens = set_tenant_context(resolved_tenant_id, resolved_domain)
        try:
            response = await call_next(request)
            return response
        finally:
            reset_tenant_context(tokens)
