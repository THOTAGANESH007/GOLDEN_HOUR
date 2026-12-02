"""add_ai_guidance_log

Revision ID: 0005_add_ai_guidance_log
Revises: 0004_add_wearable_devices
Create Date: 2026-12-02 22:58:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0005_add_ai_guidance_log'
down_revision: Union[str, None] = '0004_add_wearable_devices'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'ai_guidance_log',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('situation', sa.Text(), nullable=False),
        sa.Column('guidance_summary', sa.Text(), nullable=False),
        sa.Column('steps_count', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('source', sa.String(length=32), nullable=False, server_default='gemini'),
        sa.Column('is_fallback', sa.Boolean(), nullable=False, server_default=sa.text('false')),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_ai_guidance_log_user_id', 'ai_guidance_log', ['user_id'], unique=False)
    op.create_index('ix_ai_guidance_log_created_at', 'ai_guidance_log', ['created_at'], unique=False)


def downgrade() -> None:
    op.drop_index('ix_ai_guidance_log_created_at', table_name='ai_guidance_log')
    op.drop_index('ix_ai_guidance_log_user_id', table_name='ai_guidance_log')
    op.drop_table('ai_guidance_log')

