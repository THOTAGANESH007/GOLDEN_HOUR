import uuid

from pydantic import BaseModel, Field


class AdminLoginRequest(BaseModel):
    email: str = Field(..., min_length=3, max_length=255)
    password: str = Field(..., min_length=1, max_length=128)


class AdminRefreshRequest(BaseModel):
    refresh_token: str = Field(..., min_length=10)


class AdminUserOut(BaseModel):
    id: uuid.UUID
    email: str | None = None
    role: str
    tenant_id: uuid.UUID | None = None
    permissions: list[str] = Field(default_factory=list)


class AdminAuthTokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    user: AdminUserOut


class AdminLogoutResponse(BaseModel):
    status: str = "logged_out"
