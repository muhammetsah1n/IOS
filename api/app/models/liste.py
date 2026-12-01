from sqlalchemy import CheckConstraint, ForeignKey, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base

# Her ay kendiliğinden açılan, silinemeyen listeler: (ad, renk)
VARSAYILAN_LISTELER = (("İzlediklerim", "#1B2A4A"), ("Okuduklarım", "#B8673A"))


class Liste(Base):
    # Aylık görünümdeki bir liste: İzlediklerim, Okuduklarım ya da kullanıcının açtığı liste.
    # Listeler aya bağlıdır (ay = "2026-11"); her ay kendi listelerini tutar.
    __tablename__ = "listeler"
    __table_args__ = (
        CheckConstraint("ay ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'", name="ck_listeler_ay"),
        # Aynı ayda aynı adla iki liste açılamaz
        UniqueConstraint("kullanici_id", "ay", "ad", name="uq_listeler_kullanici_ay_ad"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    kullanici_id: Mapped[int] = mapped_column(ForeignKey("kullanicilar.id", ondelete="CASCADE"), index=True)
    ad: Mapped[str] = mapped_column(String(24))
    ay: Mapped[str] = mapped_column(String(7), index=True)
    # Listenin noktalarının rengi (tasarımdaki sekiz renkten biri)
    renk: Mapped[str] = mapped_column(String(7), default="#1B2A4A", server_default="#1B2A4A")

    # Liste silinince öğeleri de silinir
    ogeler: Mapped[list["ListeOgesi"]] = relationship(
        back_populates="liste",
        cascade="all, delete-orphan",
        passive_deletes=True,
        order_by="ListeOgesi.id",
    )

    @property
    def varsayilan(self) -> bool:
        return any(self.ad == ad for ad, _ in VARSAYILAN_LISTELER)


class ListeOgesi(Base):
    __tablename__ = "liste_ogeleri"

    id: Mapped[int] = mapped_column(primary_key=True)
    liste_id: Mapped[int] = mapped_column(ForeignKey("listeler.id", ondelete="CASCADE"), index=True)
    baslik: Mapped[str] = mapped_column(String(40))

    liste: Mapped[Liste] = relationship(back_populates="ogeler")
