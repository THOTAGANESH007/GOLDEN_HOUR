"""add_medication_reminders

Revision ID: 0009_add_medication_reminders
Revises: 0008_add_sos_events
Create Date: 2026-12-06 22:30:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0009_add_medication_reminders'
down_revision: Union[str, None] = '0008_add_sos_events'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'medication_reminders',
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
        sa.Column('medication_name', sa.String(length=200), nullable=False),
        sa.Column('dosage', sa.String(length=120), nullable=True),
        sa.Column('times', sa.JSON(), nullable=False),
        sa.Column('days', sa.JSON(), nullable=False),
        sa.Column('snooze_minutes', sa.Integer(), nullable=False, server_default='15'),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column(
            'created_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column(
            'updated_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
    )
    op.create_index(
        'ix_medication_reminders_tenant_id',
        'medication_reminders',
        ['tenant_id'],
        unique=False,
    )
    op.create_index(
        'ix_medication_reminders_user_id',
        'medication_reminders',
        ['user_id'],
        unique=False,
    )
    op.create_index(
        'ix_medication_reminders_is_active',
        'medication_reminders',
        ['is_active'],
        unique=False,
    )

    op.create_table(
        'medication_reminder_logs',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column(
            'reminder_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('medication_reminders.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column(
            'user_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=False,
        ),
        sa.Column('status', sa.String(length=32), nullable=False, server_default='taken'),
        sa.Column('scheduled_time', sa.String(length=16), nullable=True),
        sa.Column(
            'taken_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column('notes', sa.Text(), nullable=True),
    )
    op.create_index(
        'ix_medication_reminder_logs_reminder_id',
        'medication_reminder_logs',
        ['reminder_id'],
        unique=False,
    )
    op.create_index(
        'ix_medication_reminder_logs_user_id',
        'medication_reminder_logs',
        ['user_id'],
        unique=False,
    )
    op.create_index(
        'ix_medication_reminder_logs_taken_at',
        'medication_reminder_logs',
        ['taken_at'],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index('ix_medication_reminder_logs_taken_at', table_name='medication_reminder_logs')
    op.drop_index('ix_medication_reminder_logs_user_id', table_name='medication_reminder_logs')
    op.drop_index('ix_medication_reminder_logs_reminder_id', table_name='medication_reminder_logs')
    op.drop_table('medication_reminder_logs')

    op.drop_index('ix_medication_reminders_is_active', table_name='medication_reminders')
    op.drop_index('ix_medication_reminders_user_id', table_name='medication_reminders')
    op.drop_index('ix_medication_reminders_tenant_id', table_name='medication_reminders')
    op.drop_table('medication_reminders')
