from datetime import date

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.ortak import bosluklari_kirp


class NotIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"metin": "Bugün sunum çok iyi geçti."}})

    metin: str = Field(min_length=1, max_length=500)

    @field_validator("metin")
    @classmethod
    def metin_bos_olamaz(cls, deger: str) -> str:
        # Baştaki ve sondaki boşluklar atılır; satır sonları korunur
        return bosluklari_kirp(deger, "Not boş olamaz.")


class NotYaniti(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    tarih: date
    metin: str
