"""
Admin Document Management endpoints (Admin Panel Phase 4):
- GET    /api/v1/admin/documents
- GET    /api/v1/admin/documents/{document_id}
- DELETE /api/v1/admin/documents/{document_id}
"""
from datetime import date, datetime, time, timezone
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.config import get_settings
from app.database import get_db
from app.middleware.auth_middleware import require_admin_role
from app.models.document import Document
from app.models.profile import Profile
from app.models.user import User
from app.schemas.admin_documents_qr import (
    AdminDocumentDeleteResponse,
    AdminDocumentDetailResponse,
    AdminDocumentItem,
    AdminDocumentListResponse,
)
from app.services import audit_service
from app.services.storage_service import get_storage_service

router = APIRouter(prefix="/admin/documents", tags=["Admin Documents"])


def _scope_stmt(stmt, current_admin: User):
    role_upper = (getattr(current_admin, "role", "user") or "user").upper()
    admin_tenant = getattr(current_admin, "tenant_id", None)
    if role_upper != "SUPER_ADMIN" and admin_tenant is not None:
        stmt = stmt.where(Document.tenant_id == admin_tenant)
    return stmt.execution_options(bypass_tenant_filter=True)


def _build_download_url(doc: Document) -> str:
    if doc.public_url:
        return doc.public_url
    base = get_settings().api_public_base_url.rstrip("/")
    return f"{base}/api/v1/documents/raw/{doc.storage_path}"


def _to_doc_item(doc: Document) -> AdminDocumentItem:
    user = getattr(doc, "user", None)
    profile = getattr(user, "profile", None) if user else None
    return AdminDocumentItem(
        id=doc.id,
        user_id=doc.user_id,
        user_email=getattr(user, "email", None) if user else None,
        user_name=getattr(profile, "full_name", None) if profile else None,
        file_name=doc.file_name,
        file_type=doc.file_type,
        mime_type=doc.mime_type,
        file_size_bytes=int(doc.file_size_bytes),
        uploaded_at=doc.uploaded_at,
    )


@router.get("", response_model=AdminDocumentListResponse)
async def list_all_documents(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    user_id: uuid.UUID | None = Query(None),
    file_type: str | None = Query(None, max_length=50),
    search: str | None = Query(None, max_length=120),
    start_date: date | None = Query(None),
    end_date: date | None = Query(None),
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """List documents across all users with optional filters and pagination."""
    filters = []
    if user_id is not None:
        filters.append(Document.user_id == user_id)
    if file_type and file_type.strip():
        filters.append(Document.file_type == file_type.strip())
    if start_date is not None:
        filters.append(
            Document.uploaded_at >= datetime.combine(start_date, time.min, tzinfo=timezone.utc)
        )
    if end_date is not None:
        filters.append(
            Document.uploaded_at <= datetime.combine(end_date, time.max, tzinfo=timezone.utc)
        )
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        filters.append(
            or_(
                Document.file_name.ilike(pattern),
                Document.user.has(User.email.ilike(pattern)),
                Document.user.has(User.profile.has(Profile.full_name.ilike(pattern))),
            )
        )

    count_stmt = _scope_stmt(select(func.count(Document.id)).where(*filters), current_admin)
    total = int((await db.execute(count_stmt)).scalar() or 0)

    list_stmt = _scope_stmt(
        select(Document)
        .options(selectinload(Document.user).selectinload(User.profile))
        .where(*filters)
        .order_by(Document.uploaded_at.desc())
        .offset((page - 1) * page_size)
        .limit(page_size),
        current_admin,
    )
    docs = (await db.execute(list_stmt)).scalars().all()

    return AdminDocumentListResponse(
        items=[_to_doc_item(d) for d in docs],
        total=total,
        page=page,
        page_size=page_size,
    )


@router.get("/{document_id}", response_model=AdminDocumentDetailResponse)
async def get_document_detail(
    document_id: uuid.UUID,
    current_admin: User = Depends(
        require_admin_role("SUPER_ADMIN", "MANAGER", "VIEWER")
    ),
    db: AsyncSession = Depends(get_db),
):
    """Fetch a single document's metadata along with its download URL."""
    stmt = _scope_stmt(
        select(Document)
        .options(selectinload(Document.user).selectinload(User.profile))
        .where(Document.id == document_id),
        current_admin,
    )
    doc = (await db.execute(stmt)).scalar_one_or_none()
    if doc is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Document not found",
        )

    base_item = _to_doc_item(doc)
    return AdminDocumentDetailResponse(
        **base_item.model_dump(),
        storage_path=doc.storage_path,
        download_url=_build_download_url(doc),
    )


@router.delete("/{document_id}", response_model=AdminDocumentDeleteResponse)
async def delete_admin_document(
    document_id: uuid.UUID,
    request: Request,
    current_admin: User = Depends(require_admin_role("SUPER_ADMIN", "MANAGER")),
    db: AsyncSession = Depends(get_db),
):
    """Remove a document from storage and delete its database record."""
    stmt = _scope_stmt(
        select(Document).where(Document.id == document_id),
        current_admin,
    )
    doc = (await db.execute(stmt)).scalar_one_or_none()
    if doc is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Document not found",
        )

    storage = get_storage_service()
    await storage.delete_file(doc.storage_path)

    await db.delete(doc)
    await audit_service.record_admin_action(
        db,
        current_admin,
        action="document.delete",
        resource="document",
        resource_id=str(doc.id),
        details={"file_name": doc.file_name, "user_id": str(doc.user_id)},
        request=request,
    )
    await db.commit()

    return AdminDocumentDeleteResponse(status="deleted", document_id=doc.id)
