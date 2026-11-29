"""gorev_gruplari ve gorevler tabloları

Revision ID: 0003
Revises: 0002
Create Date: 2026-11-22

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0003"
down_revision: Union[str, None] = "0002"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "gorev_gruplari",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("kullanici_id", sa.Integer(), nullable=False),
        sa.Column("tarih", sa.Date(), nullable=False),
        # Boş (NULL) ad: gruba bağlı olmayan görevler ya da haftalık yapılacaklar
        sa.Column("ad", sa.String(length=100), nullable=True),
        sa.Column("tur", sa.String(length=10), server_default="gunluk", nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["kullanici_id"], ["kullanicilar.id"], ondelete="CASCADE"),
        sa.CheckConstraint("tur IN ('gunluk', 'haftalik')", name="ck_gorev_gruplari_tur"),
        sa.CheckConstraint("tur = 'gunluk' OR ad IS NULL", name="ck_gorev_gruplari_haftalik_adsiz"),
        sa.CheckConstraint(
            "tur = 'gunluk' OR EXTRACT(ISODOW FROM tarih) = 1",
            name="ck_gorev_gruplari_haftalik_pazartesi",
        ),
    )
    op.create_index("ix_gorev_gruplari_kullanici_id", "gorev_gruplari", ["kullanici_id"])
    op.create_index("ix_gorev_gruplari_tarih", "gorev_gruplari", ["tarih"])
    op.create_index(
        "ux_gorev_gruplari_adsiz",
        "gorev_gruplari",
        ["kullanici_id", "tarih", "tur"],
        unique=True,
        postgresql_where=sa.text("ad IS NULL"),
    )

    op.create_table(
        "gorevler",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("grup_id", sa.Integer(), nullable=False),
        sa.Column("metin", sa.String(length=200), nullable=False),
        sa.Column("tamamlandi", sa.Boolean(), server_default="false", nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["grup_id"], ["gorev_gruplari.id"], ondelete="CASCADE"),
    )
    op.create_index("ix_gorevler_grup_id", "gorevler", ["grup_id"])


def downgrade() -> None:
    op.drop_index("ix_gorevler_grup_id", table_name="gorevler")
    op.drop_table("gorevler")
    op.drop_index("ux_gorev_gruplari_adsiz", table_name="gorev_gruplari")
    op.drop_index("ix_gorev_gruplari_tarih", table_name="gorev_gruplari")
    op.drop_index("ix_gorev_gruplari_kullanici_id", table_name="gorev_gruplari")
    op.drop_table("gorev_gruplari")
