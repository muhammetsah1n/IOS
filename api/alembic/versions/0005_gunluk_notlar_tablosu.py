"""gunluk_notlar tablosu

Revision ID: 0005
Revises: 0004
Create Date: 2026-12-01

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0005"
down_revision: Union[str, None] = "0004"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "gunluk_notlar",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("kullanici_id", sa.Integer(), nullable=False),
        sa.Column("tarih", sa.Date(), nullable=False),
        sa.Column("metin", sa.String(length=500), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["kullanici_id"], ["kullanicilar.id"], ondelete="CASCADE"),
        sa.CheckConstraint("char_length(metin) <= 500", name="ck_gunluk_notlar_uzunluk"),
        # Her kullanıcı için günde bir not
        sa.UniqueConstraint("kullanici_id", "tarih", name="uq_gunluk_notlar_kullanici_tarih"),
    )
    op.create_index("ix_gunluk_notlar_kullanici_id", "gunluk_notlar", ["kullanici_id"])


def downgrade() -> None:
    op.drop_index("ix_gunluk_notlar_kullanici_id", table_name="gunluk_notlar")
    op.drop_table("gunluk_notlar")
