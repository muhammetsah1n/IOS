from datetime import date

from sqlalchemy import Boolean, CheckConstraint, Date, ForeignKey, Index, String, text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class GorevGrubu(Base):
    # Bir güne (ya da haftaya) ait görev grubu.
    # ad boşsa (NULL) grup "Grupsuz" görevleri tutar; her gün için en fazla bir tane olur.
    # tur = 'haftalik' olan grup "Haftalık yapılacaklar"dır: tarih haftanın pazartesisidir, adı yoktur.
    __tablename__ = "gorev_gruplari"
    __table_args__ = (
        CheckConstraint("tur IN ('gunluk', 'haftalik')", name="ck_gorev_gruplari_tur"),
        CheckConstraint("tur = 'gunluk' OR ad IS NULL", name="ck_gorev_gruplari_haftalik_adsiz"),
        # ISODOW: 1 = Pazartesi ... 7 = Pazar
        CheckConstraint(
            "tur = 'gunluk' OR EXTRACT(ISODOW FROM tarih) = 1",
            name="ck_gorev_gruplari_haftalik_pazartesi",
        ),
        # Aynı gün/hafta için ikinci bir adsız grup açılamaz
        Index(
            "ux_gorev_gruplari_adsiz",
            "kullanici_id",
            "tarih",
            "tur",
            unique=True,
            postgresql_where=text("ad IS NULL"),
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    kullanici_id: Mapped[int] = mapped_column(ForeignKey("kullanicilar.id", ondelete="CASCADE"), index=True)
    tarih: Mapped[date] = mapped_column(Date, index=True)
    ad: Mapped[str | None] = mapped_column(String(100))
    tur: Mapped[str] = mapped_column(String(10), default="gunluk", server_default="gunluk")

    # Grup silinince görevleri de silinir
    gorevler: Mapped[list["Gorev"]] = relationship(
        back_populates="grup",
        cascade="all, delete-orphan",
        passive_deletes=True,
        order_by="Gorev.id",
    )


class Gorev(Base):
    __tablename__ = "gorevler"

    id: Mapped[int] = mapped_column(primary_key=True)
    grup_id: Mapped[int] = mapped_column(ForeignKey("gorev_gruplari.id", ondelete="CASCADE"), index=True)
    metin: Mapped[str] = mapped_column(String(200))
    tamamlandi: Mapped[bool] = mapped_column(Boolean, default=False, server_default="false")

    grup: Mapped[GorevGrubu] = relationship(back_populates="gorevler")
