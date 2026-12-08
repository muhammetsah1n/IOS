from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

from app.schemas.ortak import bosluklari_kirp


class ProfilGuncellemeIstegi(BaseModel):
    # Yalnızca gönderilen alan değişir: Kullanıcı adı ve E-posta ekranları ayrı ayrı gönderir
    model_config = ConfigDict(json_schema_extra={"example": {"kullanici_adi": "Fleabag"}})

    kullanici_adi: str | None = Field(default=None, min_length=2, max_length=50)
    e_posta: EmailStr | None = None

    @field_validator("kullanici_adi")
    @classmethod
    def kullanici_adi_kirp(cls, deger: str | None) -> str | None:
        if deger is None:
            return None
        deger = bosluklari_kirp(deger, "Kullanıcı adı boş olamaz.")
        if len(deger) < 2:
            raise ValueError("Kullanıcı adı en az 2 karakter olmalı.")
        return deger

    @field_validator("e_posta")
    @classmethod
    def e_posta_kucuk_harf(cls, deger: str | None) -> str | None:
        return deger.lower() if deger is not None else None


class SifreDegistirmeIstegi(BaseModel):
    eski_sifre: str = Field(min_length=1, max_length=72)
    # Kayıt ve Yeni şifre ekranlarıyla aynı kural: en az 8 karakter
    yeni_sifre: str = Field(min_length=8, max_length=72)
