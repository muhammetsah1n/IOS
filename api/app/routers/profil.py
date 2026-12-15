import uuid

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import YUKLEME_KLASORU
from app.database import get_db
from app.guvenlik import mevcut_kullanici, sifre_dogrula, sifre_hashle
from app.models import Kullanici
from app.schemas.kullanici import KullaniciYaniti
from app.schemas.profil import ProfilGuncellemeIstegi, SifreDegistirmeIstegi
from app.schemas.sifre_sifirlama import MesajYaniti

# Tüm uç noktalar giriş yapmış kullanıcı ister; herkes yalnızca kendi profilini değiştirir.
router = APIRouter(prefix="/profil", tags=["Profil"])

# Fotoğraf en fazla 5 MB olabilir
EN_BUYUK_FOTO = 5 * 1024 * 1024

# Dosyanın türü uzantısından değil ilk baytlarından anlaşılır (uzantı kolayca değiştirilebilir)
FOTO_IMZALARI = {
    b"\xff\xd8\xff": "jpg",
    b"\x89PNG\r\n\x1a\n": "png",
}


def _foto_uzantisi(veri: bytes) -> str | None:
    for imza, uzanti in FOTO_IMZALARI.items():
        if veri.startswith(imza):
            return uzanti
    # WebP: "RIFF" + 4 bayt uzunluk + "WEBP"
    if veri[:4] == b"RIFF" and veri[8:12] == b"WEBP":
        return "webp"
    return None


def fotoyu_sil(adres: str | None) -> None:
    # adres "/uploads/profil/abc.png" biçimindedir (yönetici bir hesabı silince de kullanılır)
    if not adres:
        return
    dosya = YUKLEME_KLASORU / adres.removeprefix("/uploads/")
    dosya.unlink(missing_ok=True)


def _fotoyu_kaydet(dosya: UploadFile, klasor: str) -> str:
    # Sınırdan bir bayt fazlası okunur: o kadar gelirse dosya büyük demektir
    veri = dosya.file.read(EN_BUYUK_FOTO + 1)
    if len(veri) > EN_BUYUK_FOTO:
        raise HTTPException(status_code=status.HTTP_413_CONTENT_TOO_LARGE, detail="Fotoğraf en fazla 5 MB olabilir.")
    uzanti = _foto_uzantisi(veri)
    if uzanti is None:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Yalnızca JPEG, PNG ya da WebP fotoğraf yüklenebilir.",
        )

    # Dosya adı rastgele verilir: aynı adlı iki dosya çakışmaz, adres tahmin edilemez
    hedef_klasor = YUKLEME_KLASORU / klasor
    hedef_klasor.mkdir(parents=True, exist_ok=True)
    ad = f"{uuid.uuid4().hex}.{uzanti}"
    (hedef_klasor / ad).write_bytes(veri)
    return f"/uploads/{klasor}/{ad}"


@router.get("", response_model=KullaniciYaniti)
def profilim(kullanici: Kullanici = Depends(mevcut_kullanici)):
    return kullanici


@router.patch("", response_model=KullaniciYaniti)
def profili_guncelle(
    istek: ProfilGuncellemeIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Kullanıcı adı ve e-posta başka bir hesapta kullanılıyorsa 409 döner
    if istek.kullanici_adi is not None and istek.kullanici_adi != kullanici.kullanici_adi:
        # "Ali" ile "ali" aynı kullanıcı adı sayılır
        alinmis = db.scalar(
            select(Kullanici.id).where(
                func.lower(Kullanici.kullanici_adi) == istek.kullanici_adi.lower(),
                Kullanici.id != kullanici.id,
            )
        )
        if alinmis is not None:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Bu kullanıcı adı başka biri tarafından alınmış.")
        kullanici.kullanici_adi = istek.kullanici_adi

    if istek.e_posta is not None and istek.e_posta != kullanici.e_posta:
        alinmis = db.scalar(
            select(Kullanici.id).where(Kullanici.e_posta == istek.e_posta, Kullanici.id != kullanici.id)
        )
        if alinmis is not None:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Bu e-posta adresiyle zaten bir hesap var.")
        kullanici.e_posta = istek.e_posta

    try:
        db.commit()
    except IntegrityError:
        # Aynı anda başka biri aynı adı ya da e-postayı almış olabilir
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Bu bilgi başka bir hesapta kullanılıyor.")
    db.refresh(kullanici)
    return kullanici


@router.put("/sifre", response_model=MesajYaniti)
def sifreyi_degistir(
    istek: SifreDegistirmeIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # 401 değil 400 döner: uygulama 401'de oturumu kapatır, burada yalnızca şifre yanlıştır
    if not sifre_dogrula(istek.eski_sifre, kullanici.sifre_hash):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Eski şifren hatalı.")
    kullanici.sifre_hash = sifre_hashle(istek.yeni_sifre)
    db.commit()
    return MesajYaniti(mesaj="Şifren değiştirildi.")


@router.post("/profil-foto", response_model=KullaniciYaniti)
def profil_fotosu_yukle(
    foto: UploadFile = File(description="1:1 kırpılmış fotoğraf (JPEG, PNG ya da WebP, en fazla 5 MB)"),
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    adres = _fotoyu_kaydet(foto, "profil")
    eski = kullanici.profil_foto
    kullanici.profil_foto = adres
    db.commit()
    fotoyu_sil(eski)
    db.refresh(kullanici)
    return kullanici


@router.post("/kapak-foto", response_model=KullaniciYaniti)
def kapak_fotosu_yukle(
    foto: UploadFile = File(description="390:188 kırpılmış fotoğraf (JPEG, PNG ya da WebP, en fazla 5 MB)"),
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    adres = _fotoyu_kaydet(foto, "kapak")
    eski = kullanici.kapak_foto
    kullanici.kapak_foto = adres
    db.commit()
    fotoyu_sil(eski)
    db.refresh(kullanici)
    return kullanici
