from datetime import date

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.database import get_db
from app.guvenlik import mevcut_kullanici
from app.models import Aliskanlik, AliskanlikKaydi, Kullanici
from app.schemas.aliskanlik import AliskanlikIstegi, AliskanlikYaniti, KayitYaniti, MiktarIstegi

# Tüm uç noktalar giriş yapmış kullanıcı ister; herkes yalnızca kendi alışkanlıklarını görür.
# Başkasına ait bir alışkanlığa istek atılırsa "bulunamadı" (404) döner.
aliskanlik_router = APIRouter(prefix="/aliskanliklar", tags=["Alışkanlıklar"])
kayit_router = APIRouter(prefix="/aliskanlik-kayitlari", tags=["Alışkanlık kayıtları"])

# Kayıtlar tek istekte en fazla iki aylık aralık için istenebilir (haftalık ve aylık görünüm için yeterli)
EN_UZUN_ARALIK_GUN = 62


def _aliskanligi_bul(aliskanlik_id: int, kullanici: Kullanici, db: Session) -> Aliskanlik:
    aliskanlik = db.get(Aliskanlik, aliskanlik_id)
    if aliskanlik is None or aliskanlik.kullanici_id != kullanici.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alışkanlık bulunamadı.")
    return aliskanlik


# ---------- Alışkanlıklar ----------


@aliskanlik_router.get("", response_model=list[AliskanlikYaniti])
def aliskanliklarim(kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # Eklenme sırasıyla
    sorgu = select(Aliskanlik).where(Aliskanlik.kullanici_id == kullanici.id).order_by(Aliskanlik.id)
    return db.scalars(sorgu).all()


@aliskanlik_router.get("/{aliskanlik_id}", response_model=AliskanlikYaniti)
def aliskanlik_getir(
    aliskanlik_id: int,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    return _aliskanligi_bul(aliskanlik_id, kullanici, db)


@aliskanlik_router.post("", response_model=AliskanlikYaniti, status_code=status.HTTP_201_CREATED)
def aliskanlik_ekle(
    istek: AliskanlikIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    aliskanlik = Aliskanlik(kullanici_id=kullanici.id, **istek.model_dump())
    db.add(aliskanlik)
    db.commit()
    db.refresh(aliskanlik)
    return aliskanlik


@aliskanlik_router.put("/{aliskanlik_id}", response_model=AliskanlikYaniti)
def aliskanlik_guncelle(
    aliskanlik_id: int,
    istek: AliskanlikIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Emoji, ad, hedef ve birim birlikte değişir; geçmiş günlerin miktarları korunur
    aliskanlik = _aliskanligi_bul(aliskanlik_id, kullanici, db)
    for alan, deger in istek.model_dump().items():
        setattr(aliskanlik, alan, deger)
    db.commit()
    db.refresh(aliskanlik)
    return aliskanlik


@aliskanlik_router.delete("/{aliskanlik_id}", status_code=status.HTTP_204_NO_CONTENT)
def aliskanlik_sil(
    aliskanlik_id: int,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Alışkanlığın tüm günlük kayıtları da silinir
    aliskanlik = _aliskanligi_bul(aliskanlik_id, kullanici, db)
    db.delete(aliskanlik)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------- Günlük miktarlar ----------


@kayit_router.get("", response_model=list[KayitYaniti])
def kayitlar(
    baslangic: date,
    bitis: date,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Tarih aralığındaki (iki uç dahil) tüm alışkanlıkların miktarları.
    # Kaydı olmayan gün, o gün hiç yapılmadı (miktar 0) demektir.
    if bitis < baslangic:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Bitiş tarihi başlangıçtan önce olamaz.")
    if (bitis - baslangic).days >= EN_UZUN_ARALIK_GUN:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"En fazla {EN_UZUN_ARALIK_GUN} günlük aralık istenebilir.",
        )
    sorgu = (
        select(AliskanlikKaydi)
        .join(Aliskanlik)
        .where(
            Aliskanlik.kullanici_id == kullanici.id,
            AliskanlikKaydi.tarih >= baslangic,
            AliskanlikKaydi.tarih <= bitis,
        )
        .order_by(AliskanlikKaydi.tarih, AliskanlikKaydi.aliskanlik_id)
    )
    return db.scalars(sorgu).all()


@kayit_router.put("/{aliskanlik_id}/{tarih}", response_model=KayitYaniti)
def miktari_kaydet(
    aliskanlik_id: int,
    tarih: date,
    istek: MiktarIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # O günün miktarı yazılır ya da değiştirilir (+ / − ve doğrudan sayı girişi bunu çağırır).
    # Miktar 0 ise günün kaydı silinir.
    aliskanlik = _aliskanligi_bul(aliskanlik_id, kullanici, db)

    def gunun_kaydi() -> AliskanlikKaydi | None:
        return db.scalar(
            select(AliskanlikKaydi).where(
                AliskanlikKaydi.aliskanlik_id == aliskanlik.id,
                AliskanlikKaydi.tarih == tarih,
            )
        )

    kayit = gunun_kaydi()
    if istek.miktar == 0:
        if kayit is not None:
            db.delete(kayit)
            db.commit()
        return KayitYaniti(aliskanlik_id=aliskanlik.id, tarih=tarih, miktar=0)

    if kayit is None:
        kayit = AliskanlikKaydi(aliskanlik_id=aliskanlik.id, tarih=tarih, miktar=istek.miktar)
        db.add(kayit)
    else:
        kayit.miktar = istek.miktar
    try:
        db.commit()
    except IntegrityError:
        # Aynı anda gelen başka bir istek günün kaydını açmış olabilir; onun üzerine yazarız
        db.rollback()
        kayit = gunun_kaydi()
        kayit.miktar = istek.miktar
        db.commit()
    db.refresh(kayit)
    return kayit
