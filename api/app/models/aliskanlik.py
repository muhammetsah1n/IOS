from datetime import date

from sqlalchemy import CheckConstraint, Date, ForeignKey, Integer, String, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class Aliskanlik(Base):
    # Her gün takip edilen alışkanlık: emoji, ad, günlük hedef ve birim (ör. 💧 Su içtim, 8 bardak)
    __tablename__ = "aliskanliklar"
    __table_args__ = (CheckConstraint("hedef >= 1", name="ck_aliskanliklar_hedef"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    kullanici_id: Mapped[int] = mapped_column(ForeignKey("kullanicilar.id", ondelete="CASCADE"), index=True)
    emoji: Mapped[str] = mapped_column(String(16))
    ad: Mapped[str] = mapped_column(String(40))
    hedef: Mapped[int] = mapped_column(Integer)
    # Birim isteğe bağlıdır; yazılmadıysa boş metin
    birim: Mapped[str] = mapped_column(String(20), default="", server_default="")
    olusturma_tarihi: Mapped[date] = mapped_column(Date, server_default=func.current_date())

    # Alışkanlık silinince günlük kayıtları da silinir
    kayitlar: Mapped[list["AliskanlikKaydi"]] = relationship(
        back_populates="aliskanlik",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )


class AliskanlikKaydi(Base):
    # Bir alışkanlıkta o gün yapılan miktar; her alışkanlık için günde bir kayıt olur
    __tablename__ = "aliskanlik_kayitlari"
    __table_args__ = (
        UniqueConstraint("aliskanlik_id", "tarih", name="uq_aliskanlik_kayitlari_aliskanlik_tarih"),
        CheckConstraint("miktar >= 0", name="ck_aliskanlik_kayitlari_miktar"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    aliskanlik_id: Mapped[int] = mapped_column(ForeignKey("aliskanliklar.id", ondelete="CASCADE"), index=True)
    tarih: Mapped[date] = mapped_column(Date, index=True)
    miktar: Mapped[int] = mapped_column(Integer)

    aliskanlik: Mapped[Aliskanlik] = relationship(back_populates="kayitlar")
