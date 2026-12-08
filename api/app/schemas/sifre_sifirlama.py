from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

# 6 haneli sayısal kod
KOD_KALIBI = r"^\d{6}$"


class KodIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"e_posta": "ornek@eposta.com"}})

    e_posta: EmailStr

    @field_validator("e_posta")
    @classmethod
    def e_posta_kucuk_harf(cls, deger: str) -> str:
        return deger.lower()


class KodDogrulamaIstegi(KodIstegi):
    model_config = ConfigDict(json_schema_extra={"example": {"e_posta": "ornek@eposta.com", "kod": "123456"}})

    kod: str = Field(pattern=KOD_KALIBI)


class YeniSifreIstegi(KodDogrulamaIstegi):
    model_config = ConfigDict(
        json_schema_extra={"example": {"e_posta": "ornek@eposta.com", "kod": "123456", "yeni_sifre": "yenisifre123"}}
    )

    yeni_sifre: str = Field(min_length=8, max_length=72)


class MesajYaniti(BaseModel):
    mesaj: str
