"""add_community_forum

Revision ID: 0006_add_community_forum
Revises: 0005_add_ai_guidance_log
Create Date: 2026-12-02 23:08:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0006_add_community_forum'
down_revision: Union[str, None] = '0005_add_ai_guidance_log'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        'users',
        sa.Column('role', sa.String(length=32), nullable=False, server_default='user'),
    )
    op.add_column(
        'users',
        sa.Column('is_forum_banned', sa.Boolean(), nullable=False, server_default=sa.text('false')),
    )

    op.create_table(
        'forum_thread',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('author_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('title', sa.String(length=200), nullable=False),
        sa.Column('category', sa.String(length=64), nullable=False, server_default='general'),
        sa.Column('is_locked', sa.Boolean(), nullable=False, server_default=sa.text('false')),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_forum_thread_author_id', 'forum_thread', ['author_id'], unique=False)
    op.create_index('ix_forum_thread_created_at', 'forum_thread', ['created_at'], unique=False)

    op.create_table(
        'forum_post',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('thread_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('forum_thread.id', ondelete='CASCADE'), nullable=False),
        sa.Column('author_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('content', sa.Text(), nullable=False),
        sa.Column('is_edited', sa.Boolean(), nullable=False, server_default=sa.text('false')),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_forum_post_thread_id', 'forum_post', ['thread_id'], unique=False)
    op.create_index('ix_forum_post_author_id', 'forum_post', ['author_id'], unique=False)
    op.create_index('ix_forum_post_created_at', 'forum_post', ['created_at'], unique=False)


def downgrade() -> None:
    op.drop_index('ix_forum_post_created_at', table_name='forum_post')
    op.drop_index('ix_forum_post_author_id', table_name='forum_post')
    op.drop_index('ix_forum_post_thread_id', table_name='forum_post')
    op.drop_table('forum_post')

    op.drop_index('ix_forum_thread_created_at', table_name='forum_thread')
    op.drop_index('ix_forum_thread_author_id', table_name='forum_thread')
    op.drop_table('forum_thread')

    op.drop_column('users', 'is_forum_banned')
    op.drop_column('users', 'role')

