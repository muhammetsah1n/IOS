"""kullanicilar tablosuna kod_deneme sütunu

Revision ID: 0006
Revises: 0005
Create Date: 2026-12-08

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0006"
down_revision: Union[str, None] = "0005"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # Şifre sıfırlama kodu için yanlış deneme sayısı
    op.add_column("kullanicilar", sa.Column("kod_deneme", sa.Integer(), server_default="0", nullable=False))


def downgrade() -> None:
    op.drop_column("kullanicilar", "kod_deneme")
