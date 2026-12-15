"""aliskanliklar ve aliskanlik_kayitlari tabloları

Revision ID: 0007
Revises: 0006
Create Date: 2026-12-15

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0007"
down_revision: Union[str, None] = "0006"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "aliskanliklar",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("kullanici_id", sa.Integer(), nullable=False),
        sa.Column("emoji", sa.String(length=16), nullable=False),
        sa.Column("ad", sa.String(length=40), nullable=False),
        sa.Column("hedef", sa.Integer(), nullable=False),
        sa.Column("birim", sa.String(length=20), server_default="", nullable=False),
        sa.Column("olusturma_tarihi", sa.Date(), server_default=sa.func.current_date(), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["kullanici_id"], ["kullanicilar.id"], ondelete="CASCADE"),
        sa.CheckConstraint("hedef >= 1", name="ck_aliskanliklar_hedef"),
    )
    op.create_index("ix_aliskanliklar_kullanici_id", "aliskanliklar", ["kullanici_id"])

    op.create_table(
        "aliskanlik_kayitlari",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("aliskanlik_id", sa.Integer(), nullable=False),
        sa.Column("tarih", sa.Date(), nullable=False),
        sa.Column("miktar", sa.Integer(), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["aliskanlik_id"], ["aliskanliklar.id"], ondelete="CASCADE"),
        sa.CheckConstraint("miktar >= 0", name="ck_aliskanlik_kayitlari_miktar"),
        # Her alışkanlık için günde bir kayıt
        sa.UniqueConstraint("aliskanlik_id", "tarih", name="uq_aliskanlik_kayitlari_aliskanlik_tarih"),
    )
    op.create_index("ix_aliskanlik_kayitlari_aliskanlik_id", "aliskanlik_kayitlari", ["aliskanlik_id"])
    op.create_index("ix_aliskanlik_kayitlari_tarih", "aliskanlik_kayitlari", ["tarih"])


def downgrade() -> None:
    op.drop_index("ix_aliskanlik_kayitlari_tarih", table_name="aliskanlik_kayitlari")
    op.drop_index("ix_aliskanlik_kayitlari_aliskanlik_id", table_name="aliskanlik_kayitlari")
    op.drop_table("aliskanlik_kayitlari")
    op.drop_index("ix_aliskanliklar_kullanici_id", table_name="aliskanliklar")
    op.drop_table("aliskanliklar")
