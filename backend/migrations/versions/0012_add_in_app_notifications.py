"""add_in_app_notifications

Revision ID: 0012_add_in_app_notifications
Revises: 0011_add_insurance_info
Create Date: 2026-12-06 23:32:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0012_add_in_app_notifications'
down_revision: Union[str, None] = '0011_add_insurance_info'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'in_app_notifications',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'tenant_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('tenants.id', ondelete='SET NULL'),
            nullable=True,
        ),
        sa.Column(
            'user_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column(
            'type', sa.String(length=64), nullable=False, server_default='system_update'
        ),
        sa.Column('title', sa.String(length=200), nullable=False),
        sa.Column('body', sa.Text(), nullable=False),
        sa.Column('data', sa.JSON(), nullable=False),
        sa.Column('read', sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column(
            'created_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
    )
    op.create_index(
        'ix_in_app_notifications_tenant_id',
        'in_app_notifications',
        ['tenant_id'],
        unique=False,
    )
    op.create_index(
        'ix_in_app_notifications_user_id',
        'in_app_notifications',
        ['user_id'],
        unique=False,
    )
    op.create_index(
        'ix_in_app_notifications_type',
        'in_app_notifications',
        ['type'],
        unique=False,
    )
    op.create_index(
        'ix_in_app_notifications_read',
        'in_app_notifications',
        ['read'],
        unique=False,
    )
    op.create_index(
        'ix_in_app_notifications_created_at',
        'in_app_notifications',
        ['created_at'],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index('ix_in_app_notifications_created_at', table_name='in_app_notifications')
    op.drop_index('ix_in_app_notifications_read', table_name='in_app_notifications')
    op.drop_index('ix_in_app_notifications_type', table_name='in_app_notifications')
    op.drop_index('ix_in_app_notifications_user_id', table_name='in_app_notifications')
    op.drop_index('ix_in_app_notifications_tenant_id', table_name='in_app_notifications')
    op.drop_table('in_app_notifications')
