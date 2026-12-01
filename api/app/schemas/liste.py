from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.ortak import AY_KALIBI, bosluklari_kirp

# Tasarımdaki liste renkleri (8 renk)
ListeRengi = Literal["#1B2A4A", "#B8673A", "#3E8E6B", "#D9667F", "#4A7BD0", "#D9A12B", "#8B5CC9", "#2AA7A7"]


class ListeOlusturmaIstegi(BaseModel):
    # "Yeni liste oluştur": listenin adı, ayı ve rengi
    model_config = ConfigDict(json_schema_extra={"example": {"ay": "2026-11", "ad": "Gezilecekler", "renk": "#3E8E6B"}})

    ay: str = Field(pattern=AY_KALIBI)
    ad: str = Field(min_length=1, max_length=24)
    renk: ListeRengi = "#1B2A4A"

    @field_validator("ad")
    @classmethod
    def ad_bos_olamaz(cls, deger: str) -> str:
        return bosluklari_kirp(deger, "Liste adı boş olamaz.")


class OgeEklemeIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"liste_id": 1, "baslik": "Kürk Mantolu Madonna"}})

    liste_id: int
    baslik: str = Field(min_length=1, max_length=40)

    @field_validator("baslik")
    @classmethod
    def baslik_bos_olamaz(cls, deger: str) -> str:
        return bosluklari_kirp(deger, "Başlık boş olamaz.")


class OgeYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    liste_id: int
    baslik: str


class ListeYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    ad: str
    ay: str
    renk: str
    # İzlediklerim ve Okuduklarım her ay vardır, silinemez
    varsayilan: bool
    ogeler: list[OgeYaniti]
