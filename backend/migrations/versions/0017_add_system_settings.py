"""add_system_settings

Revision ID: 0017_add_system_settings
Revises: 0016_add_admin_audit_and_notifications
Create Date: 2026-12-07 00:35:00.000000

"""
from datetime import datetime, timezone
from typing import Sequence, Union
import uuid

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


revision: str = "0017_add_system_settings"
down_revision: Union[str, None] = "0016_add_admin_audit_and_notifications"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


SEED_SETTINGS = [
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000201")),
        "key": "MAINTENANCE_MODE",
        "value": "false",
        "value_type": "bool",
        "description": "Enable read-only / maintenance notice mode across clients.",
    },
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000202")),
        "key": "MAX_CONTACTS",
        "value": "5",
        "value_type": "int",
        "description": "Maximum emergency contacts allowed per patient profile.",
    },
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000203")),
        "key": "ENABLE_AI_ASSIST",
        "value": "true",
        "value_type": "bool",
        "description": "Enable AI first-aid guidance endpoints.",
    },
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000204")),
        "key": "ENABLE_LOCATION_SHARING",
        "value": "true",
        "value_type": "bool",
        "description": "Enable real-time GPS sharing for responders and peer radar.",
    },
]


def upgrade() -> None:
    op.create_table(
        "system_settings",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("key", sa.String(length=100), nullable=False, unique=True),
        sa.Column("value", sa.Text(), nullable=False),
        sa.Column("value_type", sa.String(length=20), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column(
            "updated_by",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_system_settings_key", "system_settings", ["key"], unique=True)

    settings_table = sa.table(
        "system_settings",
        sa.column("id", postgresql.UUID(as_uuid=True)),
        sa.column("key", sa.String),
        sa.column("value", sa.Text),
        sa.column("value_type", sa.String),
        sa.column("description", sa.Text),
        sa.column("updated_at", sa.DateTime(timezone=True)),
    )
    now = datetime.now(timezone.utc)
    op.bulk_insert(
        settings_table,
        [{**row, "updated_at": now} for row in SEED_SETTINGS],
    )


def downgrade() -> None:
    op.drop_index("ix_system_settings_key", table_name="system_settings")
    op.drop_table("system_settings")
