from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.guvenlik import yonetici_gerekli
from app.models import Kullanici
from app.routers.profil import fotoyu_sil
from app.schemas.kullanici import KullaniciYaniti
from app.schemas.yonetim import RolIstegi

# Yalnızca yönetici (admin) rolündeki kullanıcılar kullanabilir; diğerleri 403 alır.
# Rol her istekte veritabanından okunur: rolü düşürülen yöneticinin elindeki token işe yaramaz.
router = APIRouter(prefix="/yonetim/kullanicilar", tags=["Yönetim"])


def _kullaniciyi_bul(kullanici_id: int, db: Session) -> Kullanici:
    kullanici = db.get(Kullanici, kullanici_id)
    if kullanici is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Kullanıcı bulunamadı.")
    return kullanici


@router.get("", response_model=list[KullaniciYaniti])
def kullanicilari_listele(
    ara: str | None = Query(default=None, max_length=100, description="Ad, kullanıcı adı ya da e-postada geçen metin"),
    yonetici: Kullanici = Depends(yonetici_gerekli),
    db: Session = Depends(get_db),
):
    sorgu = select(Kullanici).order_by(Kullanici.id)
    if ara and ara.strip():
        kalip = f"%{ara.strip()}%"
        sorgu = sorgu.where(
            or_(Kullanici.ad.ilike(kalip), Kullanici.kullanici_adi.ilike(kalip), Kullanici.e_posta.ilike(kalip))
        )
    return db.scalars(sorgu).all()


@router.patch("/{kullanici_id}/rol", response_model=KullaniciYaniti)
def rol_degistir(
    kullanici_id: int,
    istek: RolIstegi,
    yonetici: Kullanici = Depends(yonetici_gerekli),
    db: Session = Depends(get_db),
):
    # Yönetici kendi rolünü düşüremez; böylece sistemde her zaman en az bir yönetici kalır
    if kullanici_id == yonetici.id:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Kendi rolünü değiştiremezsin.")
    kullanici = _kullaniciyi_bul(kullanici_id, db)
    kullanici.rol = istek.rol
    db.commit()
    db.refresh(kullanici)
    return kullanici


@router.delete("/{kullanici_id}", status_code=status.HTTP_204_NO_CONTENT)
def kullanici_sil(
    kullanici_id: int,
    yonetici: Kullanici = Depends(yonetici_gerekli),
    db: Session = Depends(get_db),
):
    # Hesap ve tüm verileri (planlar, görevler, listeler, notlar, alışkanlıklar) kalıcı olarak silinir.
    # Veriler veritabanında ON DELETE CASCADE ile silinir; fotoğraf dosyaları da klasörden silinir.
    if kullanici_id == yonetici.id:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Kendi hesabını buradan silemezsin.")
    kullanici = _kullaniciyi_bul(kullanici_id, db)
    fotolar = (kullanici.profil_foto, kullanici.kapak_foto)
    db.delete(kullanici)
    db.commit()
    for adres in fotolar:
        fotoyu_sil(adres)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
