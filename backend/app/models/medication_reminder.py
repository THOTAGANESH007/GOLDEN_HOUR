import uuid
from datetime import datetime, timezone

from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, JSON, String, Text, desc
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class MedicationReminder(Base):
    __tablename__ = "medication_reminders"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    tenant_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("tenants.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    medication_name: Mapped[str] = mapped_column(String(200), nullable=False)
    dosage: Mapped[str | None] = mapped_column(String(120), nullable=True)
    times: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    days: Mapped[list[int]] = mapped_column(
        JSON, nullable=False, default=lambda: [1, 2, 3, 4, 5, 6, 7]
    )
    snooze_minutes: Mapped[int] = mapped_column(Integer, nullable=False, default=15)
    is_active: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=True, index=True
    )

    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    # ── Relationships ──────────────────────────────────────────────────────
    user: Mapped["User"] = relationship(  # type: ignore[name-defined]  # noqa: F821
        "User", back_populates="medication_reminders"
    )
    logs: Mapped[list["MedicationReminderLog"]] = relationship(
        "MedicationReminderLog",
        back_populates="reminder",
        cascade="all, delete-orphan",
        order_by=lambda: desc(MedicationReminderLog.taken_at),
        lazy="selectin",
    )

    def __repr__(self) -> str:
        return (
            f"<MedicationReminder id={self.id} user_id={self.user_id} "
            f"medication={self.medication_name!r} active={self.is_active}>"
        )


class MedicationReminderLog(Base):
    __tablename__ = "medication_reminder_logs"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    reminder_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("medication_reminders.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )

    status: Mapped[str] = mapped_column(
        String(32), nullable=False, default="taken"
    )  # "taken" | "snoozed" | "skipped"
    scheduled_time: Mapped[str | None] = mapped_column(String(16), nullable=True)
    taken_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        nullable=False,
        index=True,
    )
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    # ── Relationships ──────────────────────────────────────────────────────
    reminder: Mapped["MedicationReminder"] = relationship(
        "MedicationReminder", back_populates="logs"
    )

    def __repr__(self) -> str:
        return (
            f"<MedicationReminderLog id={self.id} reminder_id={self.reminder_id} "
            f"status={self.status} taken_at={self.taken_at}>"
        )
