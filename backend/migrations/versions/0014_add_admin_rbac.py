"""add_admin_rbac

Revision ID: 0014_add_admin_rbac
Revises: 0013_add_last_nudge_at
Create Date: 2026-12-07 00:05:00.000000

"""
from datetime import datetime, timezone
from typing import Sequence, Union
import uuid

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = "0014_add_admin_rbac"
down_revision: Union[str, None] = "0013_add_last_nudge_at"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


DEFAULT_ROLES = [
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000101")),
        "name": "SUPER_ADMIN",
        "permissions": [
            "users:read",
            "users:write",
            "users:delete",
            "roles:manage",
            "tenants:manage",
            "documents:read",
            "documents:delete",
            "qr:manage",
            "notifications:send",
            "analytics:read",
            "settings:write",
            "audit:read",
            "reports:export",
            "forum:moderate",
        ],
        "description": "Full platform administrator across tenants, users, settings, and audit logs.",
    },
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000102")),
        "name": "MANAGER",
        "permissions": [
            "users:read",
            "users:write",
            "documents:read",
            "qr:manage",
            "notifications:send",
            "analytics:read",
            "audit:read",
            "reports:export",
            "forum:moderate",
        ],
        "description": "Operational manager for user support, moderation, QR management, and alerts.",
    },
    {
        "id": str(uuid.UUID("00000000-0000-0000-0000-000000000103")),
        "name": "VIEWER",
        "permissions": [
            "users:read",
            "documents:read",
            "analytics:read",
            "audit:read",
        ],
        "description": "Read-only auditor and viewer access.",
    },
]


def upgrade() -> None:
    op.add_column(
        "users",
        sa.Column("password_hash", sa.Text(), nullable=True),
    )

    op.create_table(
        "admin_roles",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("name", sa.String(length=50), nullable=False, unique=True),
        sa.Column("permissions", sa.JSON(), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_admin_roles_name", "admin_roles", ["name"], unique=True)

    admin_roles_table = sa.table(
        "admin_roles",
        sa.column("id", postgresql.UUID(as_uuid=True)),
        sa.column("name", sa.String),
        sa.column("permissions", sa.JSON),
        sa.column("description", sa.Text),
        sa.column("created_at", sa.DateTime(timezone=True)),
    )
    now = datetime.now(timezone.utc)
    op.bulk_insert(
        admin_roles_table,
        [
            {
                "id": role["id"],
                "name": role["name"],
                "permissions": role["permissions"],
                "description": role["description"],
                "created_at": now,
            }
            for role in DEFAULT_ROLES
        ],
    )


def downgrade() -> None:
    op.drop_index("ix_admin_roles_name", table_name="admin_roles")
    op.drop_table("admin_roles")
    op.drop_column("users", "password_hash")
