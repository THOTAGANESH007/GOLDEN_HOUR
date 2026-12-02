"""add_wearable_devices

Revision ID: 0004_add_wearable_devices
Revises: 0003_add_contact_groups
Create Date: 2026-12-02 22:45:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0004_add_wearable_devices'
down_revision: Union[str, None] = '0003_add_contact_groups'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'wearable_devices',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('token', sa.Text(), nullable=False, unique=True),
        sa.Column('platform', sa.String(length=32), nullable=False, server_default='wear_os'),
        sa.Column('device_name', sa.String(length=120), nullable=True),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default=sa.text('true')),
        sa.Column('registered_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('last_seen_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_wearable_devices_user_id', 'wearable_devices', ['user_id'], unique=False)
    op.create_index('ix_wearable_devices_token', 'wearable_devices', ['token'], unique=True)


def downgrade() -> None:
    op.drop_index('ix_wearable_devices_token', table_name='wearable_devices')
    op.drop_index('ix_wearable_devices_user_id', table_name='wearable_devices')
    op.drop_table('wearable_devices')

