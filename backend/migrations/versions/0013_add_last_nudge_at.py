"""add_last_nudge_at

Revision ID: 0013_add_last_nudge_at
Revises: 0012_add_in_app_notifications
Create Date: 2026-12-06 23:40:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '0013_add_last_nudge_at'
down_revision: Union[str, None] = '0012_add_in_app_notifications'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'profiles',
        sa.Column('last_nudge_at', sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column('profiles', 'last_nudge_at')
