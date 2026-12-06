import uuid
from datetime import datetime, timezone

from sqlalchemy import Boolean, DateTime, ForeignKey, String, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class User(Base):
    __tablename__ = "users"

    # ── Multi-Tenant ──────────────────────────────────────────────────────
    tenant_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("tenants.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )

    # ── Primary key ────────────────────────────────────────────────────────
    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )

    # ── Identity ───────────────────────────────────────────────────────────
    phone: Mapped[str | None] = mapped_column(
        String(20), unique=True, nullable=True, index=True
    )  # E.164 format: +91XXXXXXXXXX
    email: Mapped[str | None] = mapped_column(
        String(255), unique=True, nullable=True, index=True
    )
    google_id: Mapped[str | None] = mapped_column(
        String(128), unique=True, nullable=True, index=True
    )
    password_hash: Mapped[str | None] = mapped_column(Text, nullable=True)

    # ── FCM ───────────────────────────────────────────────────────────────
    fcm_token: Mapped[str | None] = mapped_column(Text, nullable=True)

    # ── Refresh token (server-side revocation) ─────────────────────────────
    refresh_token_hash: Mapped[str | None] = mapped_column(Text, nullable=True)

    # ── DPDPA consent ─────────────────────────────────────────────────────
    consent_given: Mapped[bool] = mapped_column(Boolean, default=False)
    consent_timestamp: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    # ── Role & Status ─────────────────────────────────────────────────────
    role: Mapped[str] = mapped_column(String(32), default="user", nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    deleted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    is_forum_banned: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    # ── Timestamps ────────────────────────────────────────────────────────
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    # ── Relationships ──────────────────────────────────────────────────────
    profile: Mapped["Profile"] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "Profile", back_populates="user", uselist=False, cascade="all, delete-orphan", lazy="selectin"
    )
    emergency_contacts: Mapped[list["EmergencyContact"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "EmergencyContact", back_populates="user", cascade="all, delete-orphan", lazy="selectin"
    )
    contact_groups: Mapped[list["ContactGroup"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "ContactGroup", back_populates="user", cascade="all, delete-orphan", lazy="selectin"
    )
    scan_events: Mapped[list["ScanEvent"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "ScanEvent", back_populates="user", cascade="all, delete-orphan"
    )
    documents: Mapped[list["Document"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "Document", back_populates="user", cascade="all, delete-orphan"
    )
    wearable_devices: Mapped[list["WearableDevice"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "WearableDevice", back_populates="user", cascade="all, delete-orphan"
    )
    ai_guidance_logs: Mapped[list["AiGuidanceLog"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "AiGuidanceLog", back_populates="user", cascade="all, delete-orphan"
    )
    forum_threads: Mapped[list["ForumThread"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "ForumThread", back_populates="author", cascade="all, delete-orphan"
    )
    forum_posts: Mapped[list["ForumPost"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "ForumPost", back_populates="author", cascade="all, delete-orphan"
    )
    sos_events: Mapped[list["SosEvent"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "SosEvent", back_populates="user", cascade="all, delete-orphan"
    )
    medication_reminders: Mapped[list["MedicationReminder"]] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "MedicationReminder", back_populates="user", cascade="all, delete-orphan"
    )

    def __repr__(self) -> str:
        return f"<User id={self.id} phone={self.phone} email={self.email}>"
