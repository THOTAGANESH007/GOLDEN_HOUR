"""
JWT auth middleware — provides get_current_user FastAPI dependency and
enforces tenant boundary alignment between JWT/User and resolved request tenant.
"""
import uuid

from fastapi import Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.middleware.tenant_middleware import (
    current_tenant_id_ctx,
    get_current_tenant_id,
)
from app.models.user import User
from app.services import auth_service

_bearer = HTTPBearer()


async def get_current_user(
    request: Request,
    credentials: HTTPAuthorizationCredentials = Depends(_bearer),
    db: AsyncSession = Depends(get_db),
) -> User:
    """
    FastAPI dependency — extracts and validates the Bearer JWT,
    returns the authenticated User ORM object, and enforces tenant isolation.
    """
    token = credentials.credentials

    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired token",
        headers={"WWW-Authenticate": "Bearer"},
    )

    try:
        payload = auth_service.decode_token(token)
        if payload.get("type") != "access":
            raise credentials_exception
        user_id: str | None = payload.get("sub")
        if user_id is None:
            raise credentials_exception
        token_tenant_raw = payload.get("tenant_id")
    except JWTError:
        raise credentials_exception

    user = await auth_service.get_user_by_id(db, uuid.UUID(user_id))
    if user is None:
        raise credentials_exception

    role = (getattr(user, "role", "user") or "user").upper()
    user_tenant_id = getattr(user, "tenant_id", None)
    if user_tenant_id is None and token_tenant_raw:
        try:
            user_tenant_id = uuid.UUID(str(token_tenant_raw))
        except ValueError:
            user_tenant_id = None

    request_tenant_id = getattr(request.state, "tenant_id", None) or get_current_tenant_id()

    if role != "SUPER_ADMIN":
        if request_tenant_id and user_tenant_id and request_tenant_id != user_tenant_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Cross-tenant access denied",
            )
        effective_tenant = user_tenant_id or request_tenant_id
        if effective_tenant is not None:
            current_tenant_id_ctx.set(effective_tenant)
            request.state.tenant_id = effective_tenant

    return user
