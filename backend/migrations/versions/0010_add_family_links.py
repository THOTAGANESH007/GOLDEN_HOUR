"""add_family_links

Revision ID: 0010_add_family_links
Revises: 0009_add_medication_reminders
Create Date: 2026-12-06 22:50:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0010_add_family_links'
down_revision: Union[str, None] = '0009_add_medication_reminders'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'family_links',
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
            'member_id',
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey('users.id', ondelete='CASCADE'),
            nullable=True,
        ),
        sa.Column('invited_contact', sa.String(length=255), nullable=False),
        sa.Column('invited_name', sa.String(length=200), nullable=True),
        sa.Column('role', sa.String(length=32), nullable=False, server_default='viewer'),
        sa.Column('status', sa.String(length=32), nullable=False, server_default='pending'),
        sa.Column(
            'invited_at',
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column('accepted_at', sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index('ix_family_links_tenant_id', 'family_links', ['tenant_id'], unique=False)
    op.create_index('ix_family_links_user_id', 'family_links', ['user_id'], unique=False)
    op.create_index('ix_family_links_member_id', 'family_links', ['member_id'], unique=False)
    op.create_index(
        'ix_family_links_invited_contact', 'family_links', ['invited_contact'], unique=False
    )
    op.create_index('ix_family_links_role', 'family_links', ['role'], unique=False)
    op.create_index('ix_family_links_status', 'family_links', ['status'], unique=False)


def downgrade() -> None:
    op.drop_index('ix_family_links_status', table_name='family_links')
    op.drop_index('ix_family_links_role', table_name='family_links')
    op.drop_index('ix_family_links_invited_contact', table_name='family_links')
    op.drop_index('ix_family_links_member_id', table_name='family_links')
    op.drop_index('ix_family_links_user_id', table_name='family_links')
    op.drop_index('ix_family_links_tenant_id', table_name='family_links')
    op.drop_table('family_links')
