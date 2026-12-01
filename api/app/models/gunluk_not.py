from datetime import date

from sqlalchemy import CheckConstraint, Date, ForeignKey, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class GunlukNot(Base):
    # Kullanıcının bir güne yazdığı not; her kullanıcı için günde en fazla bir not olur
    __tablename__ = "gunluk_notlar"
    __table_args__ = (
        UniqueConstraint("kullanici_id", "tarih", name="uq_gunluk_notlar_kullanici_tarih"),
        CheckConstraint("char_length(metin) <= 500", name="ck_gunluk_notlar_uzunluk"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    kullanici_id: Mapped[int] = mapped_column(ForeignKey("kullanicilar.id", ondelete="CASCADE"), index=True)
    tarih: Mapped[date] = mapped_column(Date)
    metin: Mapped[str] = mapped_column(String(500))
