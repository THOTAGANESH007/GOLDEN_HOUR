"""add_user_status_and_soft_delete

Revision ID: 0015_add_user_status_and_soft_delete
Revises: 0014_add_admin_rbac
Create Date: 2026-12-07 00:15:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = "0015_add_user_status_and_soft_delete"
down_revision: Union[str, None] = "0014_add_admin_rbac"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Alembic creates alembic_version.version_num as VARCHAR(32), but this
    # revision ID (36 chars) and 0016's (38 chars) are longer. Widen it first,
    # in the same transaction, so the version stamp UPDATE succeeds on Postgres.
    # SQLite does not enforce VARCHAR length, so it needs no change.
    if op.get_bind().dialect.name == "postgresql":
        op.alter_column(
            "alembic_version",
            "version_num",
            type_=sa.String(64),
            existing_type=sa.String(32),
            existing_nullable=False,
        )

    op.add_column(
        "users",
        sa.Column(
            "is_active",
            sa.Boolean(),
            nullable=False,
            server_default=sa.text("true"),
        ),
    )
    op.add_column(
        "users",
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("users", "deleted_at")
    op.drop_column("users", "is_active")
