"""listeler ve liste_ogeleri tabloları

Revision ID: 0004
Revises: 0003
Create Date: 2026-12-01

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

revision: str = "0004"
down_revision: Union[str, None] = "0003"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "listeler",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("kullanici_id", sa.Integer(), nullable=False),
        # İzlediklerim, Okuduklarım ya da kullanıcının açtığı listenin adı
        sa.Column("ad", sa.String(length=24), nullable=False),
        # Listenin ait olduğu ay, "2026-11" biçiminde
        sa.Column("ay", sa.String(length=7), nullable=False),
        sa.Column("renk", sa.String(length=7), server_default="#1B2A4A", nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["kullanici_id"], ["kullanicilar.id"], ondelete="CASCADE"),
        sa.CheckConstraint("ay ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'", name="ck_listeler_ay"),
        sa.UniqueConstraint("kullanici_id", "ay", "ad", name="uq_listeler_kullanici_ay_ad"),
    )
    op.create_index("ix_listeler_kullanici_id", "listeler", ["kullanici_id"])
    op.create_index("ix_listeler_ay", "listeler", ["ay"])

    op.create_table(
        "liste_ogeleri",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("liste_id", sa.Integer(), nullable=False),
        sa.Column("baslik", sa.String(length=40), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.ForeignKeyConstraint(["liste_id"], ["listeler.id"], ondelete="CASCADE"),
    )
    op.create_index("ix_liste_ogeleri_liste_id", "liste_ogeleri", ["liste_id"])


def downgrade() -> None:
    op.drop_index("ix_liste_ogeleri_liste_id", table_name="liste_ogeleri")
    op.drop_table("liste_ogeleri")
    op.drop_index("ix_listeler_ay", table_name="listeler")
    op.drop_index("ix_listeler_kullanici_id", table_name="listeler")
    op.drop_table("listeler")
