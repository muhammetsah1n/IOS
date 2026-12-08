import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.eposta import sifirlama_kodu_gonder
from app.guvenlik import sifre_dogrula, sifre_hashle
from app.models import Kullanici
from app.schemas.sifre_sifirlama import KodDogrulamaIstegi, KodIstegi, MesajYaniti, YeniSifreIstegi

# Şifre sıfırlama üç adımdır (giriş yapmadan kullanılır):
# 1) e-posta girilir, o adrese 6 haneli kod gönderilir
# 2) kod doğrulanır (Kod ekranı)
# 3) kod ile birlikte yeni şifre gönderilir (Yeni şifre ekranı)
router = APIRouter(prefix="/auth/sifre-sifirlama", tags=["Şifre sıfırlama"])

KOD_SURE_DAKIKA = 15
# Aynı hesap için yeni kod istemeden önce beklenecek süre
TEKRAR_GONDERME_SANIYE = 60
# Bu kadar yanlış denemeden sonra kod geçersiz olur ve yeni kod istenmesi gerekir
EN_FAZLA_DENEME = 5

KOD_HATALI = "Kod hatalı. Lütfen tekrar dene."


def _simdi() -> datetime:
    # Veritabanında saat dilimi olmadan UTC olarak tutulur
    return datetime.now(timezone.utc).replace(tzinfo=None)


def _kullaniciyi_bul(e_posta: str, db: Session) -> Kullanici | None:
    return db.scalar(select(Kullanici).where(Kullanici.e_posta == e_posta))


def _kodu_kontrol_et(istek: KodDogrulamaIstegi, db: Session) -> Kullanici:
    kullanici = _kullaniciyi_bul(istek.e_posta, db)
    # Hesap yoksa da aynı mesaj döner; böylece hangi e-postaların kayıtlı olduğu öğrenilemez
    if kullanici is None or kullanici.sifirlama_kodu is None or kullanici.kod_son_gecerlilik is None:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=KOD_HATALI)

    if kullanici.kod_son_gecerlilik < _simdi():
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Kodun süresi doldu. Yeni kod iste.")

    if kullanici.kod_deneme >= EN_FAZLA_DENEME:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Çok fazla hatalı deneme yapıldı. Yeni kod iste.",
        )

    if not sifre_dogrula(istek.kod, kullanici.sifirlama_kodu):
        kullanici.kod_deneme += 1
        db.commit()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=KOD_HATALI)

    return kullanici


@router.post("/kod", response_model=MesajYaniti)
def kod_gonder(istek: KodIstegi, arka_plan: BackgroundTasks, db: Session = Depends(get_db)):
    kullanici = _kullaniciyi_bul(istek.e_posta, db)
    mesaj = MesajYaniti(mesaj="Bu e-posta adresiyle bir hesap varsa 6 haneli kod gönderildi.")
    # Hesap yoksa da aynı yanıt döner (kayıtlı e-postalar bu uç noktayla taranamasın)
    if kullanici is None:
        return mesaj

    simdi = _simdi()
    if kullanici.kod_son_gecerlilik is not None:
        gonderilme = kullanici.kod_son_gecerlilik - timedelta(minutes=KOD_SURE_DAKIKA)
        if simdi - gonderilme < timedelta(seconds=TEKRAR_GONDERME_SANIYE):
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Yeni kod istemeden önce bir dakika bekle.",
            )

    # secrets, tahmin edilemeyen rastgele sayı üretir; kod 000000–999999 arasıdır
    kod = f"{secrets.randbelow(1_000_000):06d}"
    kullanici.sifirlama_kodu = sifre_hashle(kod)
    kullanici.kod_son_gecerlilik = simdi + timedelta(minutes=KOD_SURE_DAKIKA)
    kullanici.kod_deneme = 0
    db.commit()

    # E-posta yanıt döndükten sonra gönderilir; uygulama SMTP sunucusunu beklemez
    arka_plan.add_task(sifirlama_kodu_gonder, kullanici.e_posta, kod, KOD_SURE_DAKIKA)
    return mesaj


@router.post("/dogrula", response_model=MesajYaniti)
def kodu_dogrula(istek: KodDogrulamaIstegi, db: Session = Depends(get_db)):
    # Kod ekranında "Gönder"e basılınca çağrılır; kod doğruysa Yeni şifre ekranına geçilir.
    # Kod burada silinmez, yeni şifreyle birlikte bir kez daha gönderilir.
    _kodu_kontrol_et(istek, db)
    return MesajYaniti(mesaj="Kod doğru.")


@router.post("/yeni-sifre", response_model=MesajYaniti)
def yeni_sifre_belirle(istek: YeniSifreIstegi, db: Session = Depends(get_db)):
    kullanici = _kodu_kontrol_et(istek, db)
    kullanici.sifre_hash = sifre_hashle(istek.yeni_sifre)
    # Kod bir kez kullanılır
    kullanici.sifirlama_kodu = None
    kullanici.kod_son_gecerlilik = None
    kullanici.kod_deneme = 0
    db.commit()
    return MesajYaniti(mesaj="Şifren güncellendi. Yeni şifrenle giriş yapabilirsin.")
