"""add_insurance_info

Revision ID: 0011_add_insurance_info
Revises: 0010_add_family_links
Create Date: 2026-12-06 23:12:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '0011_add_insurance_info'
down_revision: Union[str, None] = '0010_add_family_links'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column('profiles', sa.Column('insurance_info', sa.JSON(), nullable=True))
    op.add_column(
        'profiles',
        sa.Column(
            'show_insurance',
            sa.Boolean(),
            nullable=False,
            server_default=sa.true(),
        ),
    )


def downgrade() -> None:
    op.drop_column('profiles', 'show_insurance')
    op.drop_column('profiles', 'insurance_info')
