from datetime import date, timedelta
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

GrupTuru = Literal["gunluk", "haftalik"]


def haftanin_pazartesisi(gun: date) -> date:
    # date.weekday(): 0 = Pazartesi ... 6 = Pazar
    return gun - timedelta(days=gun.weekday())


def _bosluklari_kirp(deger: str, mesaj: str) -> str:
    deger = deger.strip()
    if not deger:
        raise ValueError(mesaj)
    return deger


class GrupEklemeIstegi(BaseModel):
    # Adı olan (ör. "Matematik") günlük grup açar.
    # Grupsuz görevlerin ve haftalık yapılacakların grubu görev eklenirken kendiliğinden açılır.
    model_config = ConfigDict(json_schema_extra={"example": {"tarih": "2026-11-03", "ad": "Matematik"}})

    tarih: date
    ad: str = Field(min_length=1, max_length=100)

    @field_validator("ad")
    @classmethod
    def ad_bos_olamaz(cls, deger: str) -> str:
        return _bosluklari_kirp(deger, "Grup adı boş olamaz.")


class GrupGuncellemeIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"ad": "Günlük işler"}})

    ad: str = Field(min_length=1, max_length=100)

    @field_validator("ad")
    @classmethod
    def ad_bos_olamaz(cls, deger: str) -> str:
        return _bosluklari_kirp(deger, "Grup adı boş olamaz.")


class GorevEklemeIstegi(BaseModel):
    # İki şekilde görev eklenir:
    #  - grup_id verilir: görev o gruba eklenir
    #  - grup_id verilmez, tarih (ve tur) verilir: görev o günün grupsuz görevlerine
    #    ya da (tur = "haftalik") o haftanın haftalık yapılacaklarına eklenir
    model_config = ConfigDict(
        json_schema_extra={
            "examples": [
                {"metin": "Türev çalış", "grup_id": 1},
                {"metin": "Faturayı öde", "tarih": "2026-11-03", "tur": "gunluk"},
                {"metin": "Camları sil", "tarih": "2026-11-03", "tur": "haftalik"},
            ]
        }
    )

    metin: str = Field(min_length=1, max_length=200)
    grup_id: int | None = None
    tarih: date | None = None
    tur: GrupTuru = "gunluk"

    @field_validator("metin")
    @classmethod
    def metin_bos_olamaz(cls, deger: str) -> str:
        return _bosluklari_kirp(deger, "Görev boş olamaz.")

    @model_validator(mode="after")
    def grup_ya_da_tarih(self):
        if self.grup_id is None and self.tarih is None:
            raise ValueError("Görevin grubu (grup_id) ya da tarihi verilmeli.")
        # Haftalık görevler haftanın pazartesisine kaydedilir
        if self.tarih is not None and self.tur == "haftalik":
            self.tarih = haftanin_pazartesisi(self.tarih)
        return self


class GorevGuncellemeIstegi(BaseModel):
    # Tüm alanlar gönderilir ("Tamamlandı" işareti de bununla)
    model_config = ConfigDict(json_schema_extra={"example": {"metin": "Türev çalış", "tamamlandi": True}})

    metin: str = Field(min_length=1, max_length=200)
    tamamlandi: bool = False

    @field_validator("metin")
    @classmethod
    def metin_bos_olamaz(cls, deger: str) -> str:
        return _bosluklari_kirp(deger, "Görev boş olamaz.")


class GorevYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    grup_id: int
    metin: str
    tamamlandi: bool


class GrupYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    tarih: date
    # null: grupsuz görevler ya da haftalık yapılacaklar
    ad: str | None
    tur: GrupTuru
    gorevler: list[GorevYaniti]
