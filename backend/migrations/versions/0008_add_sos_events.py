"""add_sos_events

Revision ID: 0008_add_sos_events
Revises: 0007_add_multi_tenant
Create Date: 2026-12-05 00:22:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0008_add_sos_events'
down_revision: Union[str, None] = '0007_add_multi_tenant'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'sos_events',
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
        sa.Column('lat', sa.Float(), nullable=True),
        sa.Column('lon', sa.Float(), nullable=True),
        sa.Column('battery_percent', sa.Integer(), nullable=True),
        sa.Column('profile_link', sa.Text(), nullable=True),
        sa.Column('maps_url', sa.Text(), nullable=True),
        sa.Column('status', sa.String(length=32), nullable=False, server_default='active'),
        sa.Column(
            'triggered_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column('resolved_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index('ix_sos_events_tenant_id', 'sos_events', ['tenant_id'], unique=False)
    op.create_index('ix_sos_events_user_id', 'sos_events', ['user_id'], unique=False)
    op.create_index('ix_sos_events_status', 'sos_events', ['status'], unique=False)
    op.create_index('ix_sos_events_triggered_at', 'sos_events', ['triggered_at'], unique=False)


def downgrade() -> None:
    op.drop_index('ix_sos_events_triggered_at', table_name='sos_events')
    op.drop_index('ix_sos_events_status', table_name='sos_events')
    op.drop_index('ix_sos_events_user_id', table_name='sos_events')
    op.drop_index('ix_sos_events_tenant_id', table_name='sos_events')
    op.drop_table('sos_events')

