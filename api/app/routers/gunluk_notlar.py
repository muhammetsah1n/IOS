from datetime import date

from fastapi import APIRouter, Depends, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.guvenlik import mevcut_kullanici
from app.models import GunlukNot, Kullanici
from app.schemas.gunluk_not import NotIstegi, NotYaniti

# Her kullanıcının her güne en fazla bir notu olur; not tarihle bulunur.
# Tüm uç noktalar giriş yapmış kullanıcı ister; herkes yalnızca kendi notlarını görür.
router = APIRouter(prefix="/gunluk-notlar", tags=["Günlük notlar"])


def _notu_bul(tarih: date, kullanici: Kullanici, db: Session) -> GunlukNot | None:
    return db.scalar(select(GunlukNot).where(GunlukNot.kullanici_id == kullanici.id, GunlukNot.tarih == tarih))


@router.get("", response_model=NotYaniti | None)
def gunun_notu(tarih: date, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # O güne not yazılmadıysa null döner
    return _notu_bul(tarih, kullanici, db)


@router.put("/{tarih}", response_model=NotYaniti)
def notu_kaydet(
    tarih: date,
    istek: NotIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Günün notu yoksa yazılır, varsa yenisiyle değiştirilir
    gunluk_not = _notu_bul(tarih, kullanici, db)
    if gunluk_not is None:
        gunluk_not = GunlukNot(kullanici_id=kullanici.id, tarih=tarih, metin=istek.metin)
        db.add(gunluk_not)
    else:
        gunluk_not.metin = istek.metin
    try:
        db.commit()
    except IntegrityError:
        # Aynı anda gelen başka bir istek notu yazmış olabilir; onun üzerine yazarız
        db.rollback()
        gunluk_not = _notu_bul(tarih, kullanici, db)
        gunluk_not.metin = istek.metin
        db.commit()
    db.refresh(gunluk_not)
    return gunluk_not


@router.delete("/{tarih}", status_code=status.HTTP_204_NO_CONTENT)
def notu_sil(tarih: date, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # Not zaten yoksa da 204 döner (not alanı boşaltılınca çağrılır)
    gunluk_not = _notu_bul(tarih, kullanici, db)
    if gunluk_not is not None:
        db.delete(gunluk_not)
        db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
