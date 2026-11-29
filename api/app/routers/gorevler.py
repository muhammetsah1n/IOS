from datetime import date

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import case, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, selectinload

from app.database import get_db
from app.guvenlik import mevcut_kullanici
from app.models import Gorev, GorevGrubu, Kullanici
from app.schemas.gorev import (
    GorevEklemeIstegi,
    GorevGuncellemeIstegi,
    GorevYaniti,
    GrupEklemeIstegi,
    GrupGuncellemeIstegi,
    GrupYaniti,
    haftanin_pazartesisi,
)

# Tüm uç noktalar giriş yapmış kullanıcı ister; herkes yalnızca kendi gruplarını ve görevlerini görür.
# Başkasına ait bir kayda istek atılırsa "bulunamadı" (404) döner.
grup_router = APIRouter(prefix="/gorev-gruplari", tags=["Görev grupları"])
gorev_router = APIRouter(prefix="/gorevler", tags=["Görevler"])


def _grubu_bul(grup_id: int, kullanici: Kullanici, db: Session) -> GorevGrubu:
    grup = db.get(GorevGrubu, grup_id)
    if grup is None or grup.kullanici_id != kullanici.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Grup bulunamadı.")
    return grup


def _gorevi_bul(gorev_id: int, kullanici: Kullanici, db: Session) -> Gorev:
    gorev = db.get(Gorev, gorev_id)
    if gorev is None or gorev.grup.kullanici_id != kullanici.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Görev bulunamadı.")
    return gorev


def _adsiz_grup(kullanici: Kullanici, tarih: date, tur: str, db: Session) -> GorevGrubu:
    # Günün grupsuz görevlerinin (ya da haftanın haftalık yapılacaklarının) grubunu bulur; yoksa açar
    sorgu = select(GorevGrubu).where(
        GorevGrubu.kullanici_id == kullanici.id,
        GorevGrubu.tarih == tarih,
        GorevGrubu.tur == tur,
        GorevGrubu.ad.is_(None),
    )
    grup = db.scalar(sorgu)
    if grup is not None:
        return grup

    grup = GorevGrubu(kullanici_id=kullanici.id, tarih=tarih, ad=None, tur=tur)
    db.add(grup)
    try:
        db.flush()
    except IntegrityError:
        # Aynı anda gelen başka bir istek grubu açmış olabilir; onu kullanırız
        db.rollback()
        grup = db.scalar(sorgu)
    return grup


# ---------- Görev grupları ----------


@grup_router.get("", response_model=list[GrupYaniti])
def gunun_gruplari(tarih: date, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # Günün grupları (adlılar, sonra grupsuz görevler) ve o haftanın "Haftalık yapılacaklar" grubu
    pazartesi = haftanin_pazartesisi(tarih)
    sira = case(
        (GorevGrubu.tur == "haftalik", 2),
        (GorevGrubu.ad.is_(None), 1),
        else_=0,
    )
    sorgu = (
        select(GorevGrubu)
        .where(
            GorevGrubu.kullanici_id == kullanici.id,
            or_(
                (GorevGrubu.tur == "gunluk") & (GorevGrubu.tarih == tarih),
                (GorevGrubu.tur == "haftalik") & (GorevGrubu.tarih == pazartesi),
            ),
        )
        .options(selectinload(GorevGrubu.gorevler))
        .order_by(sira, GorevGrubu.id)
    )
    return db.scalars(sorgu).all()


@grup_router.get("/{grup_id}", response_model=GrupYaniti)
def grup_getir(grup_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    return _grubu_bul(grup_id, kullanici, db)


@grup_router.post("", response_model=GrupYaniti, status_code=status.HTTP_201_CREATED)
def grup_ekle(istek: GrupEklemeIstegi, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    grup = GorevGrubu(kullanici_id=kullanici.id, tarih=istek.tarih, ad=istek.ad, tur="gunluk")
    db.add(grup)
    db.commit()
    db.refresh(grup)
    return grup


@grup_router.put("/{grup_id}", response_model=GrupYaniti)
def grup_guncelle(
    grup_id: int,
    istek: GrupGuncellemeIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    grup = _grubu_bul(grup_id, kullanici, db)
    if grup.ad is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Grupsuz görevlerin ve haftalık yapılacakların adı değiştirilemez.",
        )
    grup.ad = istek.ad
    db.commit()
    db.refresh(grup)
    return grup


@grup_router.delete("/{grup_id}", status_code=status.HTTP_204_NO_CONTENT)
def grup_sil(grup_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # Grubun görevleri de silinir
    grup = _grubu_bul(grup_id, kullanici, db)
    db.delete(grup)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------- Görevler ----------


@gorev_router.get("/{gorev_id}", response_model=GorevYaniti)
def gorev_getir(gorev_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    return _gorevi_bul(gorev_id, kullanici, db)


@gorev_router.post("", response_model=GorevYaniti, status_code=status.HTTP_201_CREATED)
def gorev_ekle(istek: GorevEklemeIstegi, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    if istek.grup_id is not None:
        grup = _grubu_bul(istek.grup_id, kullanici, db)
    else:
        grup = _adsiz_grup(kullanici, istek.tarih, istek.tur, db)

    gorev = Gorev(grup_id=grup.id, metin=istek.metin, tamamlandi=False)
    db.add(gorev)
    db.commit()
    db.refresh(gorev)
    return gorev


@gorev_router.put("/{gorev_id}", response_model=GorevYaniti)
def gorev_guncelle(
    gorev_id: int,
    istek: GorevGuncellemeIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    gorev = _gorevi_bul(gorev_id, kullanici, db)
    gorev.metin = istek.metin
    gorev.tamamlandi = istek.tamamlandi
    db.commit()
    db.refresh(gorev)
    return gorev


@gorev_router.delete("/{gorev_id}", status_code=status.HTTP_204_NO_CONTENT)
def gorev_sil(gorev_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    gorev = _gorevi_bul(gorev_id, kullanici, db)
    grup = gorev.grup
    db.delete(gorev)
    db.flush()
    # Grupsuz görevlerin / haftalık yapılacakların grubu boş kalınca o da silinir (adlı gruplar kalır)
    db.refresh(grup)
    if grup.ad is None and not grup.gorevler:
        db.delete(grup)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
