"""add_multi_tenant

Revision ID: 0007_add_multi_tenant
Revises: 0006_add_community_forum
Create Date: 2026-12-02 23:55:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql


# revision identifiers, used by Alembic.
revision: str = '0007_add_multi_tenant'
down_revision: Union[str, None] = '0006_add_community_forum'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

TENANT_SCOPED_TABLES = ('users', 'profiles', 'documents', 'scan_events')


def upgrade() -> None:
    op.create_table(
        'tenants',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('name', sa.String(length=200), nullable=False),
        sa.Column('domain', sa.String(length=255), nullable=False),
        sa.Column('status', sa.String(length=32), nullable=False, server_default='active'),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index('ix_tenants_domain', 'tenants', ['domain'], unique=True)

    for table in TENANT_SCOPED_TABLES:
        op.add_column(
            table,
            sa.Column(
                'tenant_id',
                postgresql.UUID(as_uuid=True),
                sa.ForeignKey('tenants.id', ondelete='SET NULL'),
                nullable=True,
            ),
        )
        op.create_index(f'ix_{table}_tenant_id', table, ['tenant_id'], unique=False)


def downgrade() -> None:
    for table in reversed(TENANT_SCOPED_TABLES):
        op.drop_index(f'ix_{table}_tenant_id', table_name=table)
        op.drop_column(table, 'tenant_id')

    op.drop_index('ix_tenants_domain', table_name='tenants')
    op.drop_table('tenants')

