from datetime import date

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.ortak import bosluklari_kirp


class AliskanlikIstegi(BaseModel):
    # Alışkanlık ekleme ve düzenleme (PUT tüm alanları birlikte gönderir)
    model_config = ConfigDict(
        json_schema_extra={"example": {"emoji": "💧", "ad": "Su içtim", "hedef": 8, "birim": "bardak"}}
    )

    emoji: str = Field(min_length=1, max_length=16)
    ad: str = Field(min_length=1, max_length=40)
    # Günlük hedef miktarı
    hedef: int = Field(ge=1, le=10000)
    birim: str = Field(default="", max_length=20)

    @field_validator("emoji")
    @classmethod
    def emoji_bos_olamaz(cls, deger: str) -> str:
        return bosluklari_kirp(deger, "Emoji boş olamaz.")

    @field_validator("ad")
    @classmethod
    def ad_bos_olamaz(cls, deger: str) -> str:
        return bosluklari_kirp(deger, "Alışkanlık adı boş olamaz.")

    @field_validator("birim")
    @classmethod
    def birim_kirp(cls, deger: str) -> str:
        return deger.strip()


class AliskanlikYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    emoji: str
    ad: str
    hedef: int
    birim: str
    olusturma_tarihi: date


class MiktarIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"miktar": 5}})

    # O gün yapılan miktar; 0 yazılırsa günün kaydı silinir
    miktar: int = Field(ge=0, le=100000)


class KayitYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    aliskanlik_id: int
    tarih: date
    miktar: int


class GunMiktari(BaseModel):
    tarih: date
    miktar: int
    # Gün istatistiğe girdi mi (alışkanlık eklenmeden önceki ve gelecekteki günler girmez)
    sayildi: bool


class AylikIstatistik(BaseModel):
    # İstatistiğe giren gün sayısı: ayın başından (alışkanlık sonra eklendiyse eklendiği günden) bugüne kadar
    sayilan_gun: int
    # Hedefin tutturulduğu gün sayısı
    hedef_tuttu: int
    # Sayılan günlerde yapılan toplam miktar / sayılan gün (bir ondalık)
    gunluk_ortalama: float
    # Hedefin art arda tutturulduğu en uzun gün dizisi
    en_uzun_seri: int


class AylikGorunumYaniti(BaseModel):
    aliskanlik_id: int
    ay: str
    hedef: int
    # Ayın her günü (kaydı olmayan günün miktarı 0)
    gunler: list[GunMiktari]
    istatistik: AylikIstatistik
