from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import case, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, selectinload

from app.database import get_db
from app.guvenlik import mevcut_kullanici
from app.models import Kullanici, Liste, ListeOgesi
from app.models.liste import VARSAYILAN_LISTELER
from app.schemas.liste import ListeOlusturmaIstegi, ListeYaniti, OgeEklemeIstegi, OgeYaniti
from app.schemas.ortak import AY_KALIBI

# Tüm uç noktalar giriş yapmış kullanıcı ister; herkes yalnızca kendi listelerini görür.
# Başkasına ait bir kayda istek atılırsa "bulunamadı" (404) döner.
liste_router = APIRouter(prefix="/listeler", tags=["Listeler"])
oge_router = APIRouter(prefix="/liste-ogeleri", tags=["Liste öğeleri"])


def _listeyi_bul(liste_id: int, kullanici: Kullanici, db: Session) -> Liste:
    liste = db.get(Liste, liste_id)
    if liste is None or liste.kullanici_id != kullanici.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Liste bulunamadı.")
    return liste


def _ogeyi_bul(oge_id: int, kullanici: Kullanici, db: Session) -> ListeOgesi:
    oge = db.get(ListeOgesi, oge_id)
    if oge is None or oge.liste.kullanici_id != kullanici.id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Öğe bulunamadı.")
    return oge


def _varsayilanlari_ac(kullanici: Kullanici, ay: str, db: Session) -> None:
    # İzlediklerim ve Okuduklarım her ay vardır; o ay ilk kez açılınca oluşturulur
    mevcut = set(db.scalars(select(Liste.ad).where(Liste.kullanici_id == kullanici.id, Liste.ay == ay)))
    eksikler = [(ad, renk) for ad, renk in VARSAYILAN_LISTELER if ad not in mevcut]
    if not eksikler:
        return
    for ad, renk in eksikler:
        db.add(Liste(kullanici_id=kullanici.id, ay=ay, ad=ad, renk=renk))
    try:
        db.commit()
    except IntegrityError:
        # Aynı anda gelen başka bir istek listeleri açmış olabilir
        db.rollback()


# ---------- Listeler ----------


@liste_router.get("", response_model=list[ListeYaniti])
def ayin_listeleri(
    ay: str = Query(pattern=AY_KALIBI, examples=["2026-11"]),
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    # Ayın listeleri öğeleriyle birlikte: önce İzlediklerim ve Okuduklarım, sonra kullanıcının açtıkları
    _varsayilanlari_ac(kullanici, ay, db)
    sira = case(
        *[(Liste.ad == ad, i) for i, (ad, _) in enumerate(VARSAYILAN_LISTELER)],
        else_=len(VARSAYILAN_LISTELER),
    )
    sorgu = (
        select(Liste)
        .where(Liste.kullanici_id == kullanici.id, Liste.ay == ay)
        .options(selectinload(Liste.ogeler))
        .order_by(sira, Liste.id)
    )
    return db.scalars(sorgu).all()


@liste_router.get("/{liste_id}", response_model=ListeYaniti)
def liste_getir(liste_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    return _listeyi_bul(liste_id, kullanici, db)


@liste_router.post("", response_model=ListeYaniti, status_code=status.HTTP_201_CREATED)
def liste_olustur(
    istek: ListeOlusturmaIstegi,
    kullanici: Kullanici = Depends(mevcut_kullanici),
    db: Session = Depends(get_db),
):
    liste = Liste(kullanici_id=kullanici.id, ay=istek.ay, ad=istek.ad, renk=istek.renk)
    db.add(liste)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Bu ay için bu adla bir liste zaten var.")
    db.refresh(liste)
    return liste


@liste_router.delete("/{liste_id}", status_code=status.HTTP_204_NO_CONTENT)
def liste_sil(liste_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    # Listenin öğeleri de silinir
    liste = _listeyi_bul(liste_id, kullanici, db)
    if liste.varsayilan:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Bu liste silinemez.")
    db.delete(liste)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------- Liste öğeleri ----------


@oge_router.post("", response_model=OgeYaniti, status_code=status.HTTP_201_CREATED)
def oge_ekle(istek: OgeEklemeIstegi, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    liste = _listeyi_bul(istek.liste_id, kullanici, db)
    oge = ListeOgesi(liste_id=liste.id, baslik=istek.baslik)
    db.add(oge)
    db.commit()
    db.refresh(oge)
    return oge


@oge_router.delete("/{oge_id}", status_code=status.HTTP_204_NO_CONTENT)
def oge_sil(oge_id: int, kullanici: Kullanici = Depends(mevcut_kullanici), db: Session = Depends(get_db)):
    oge = _ogeyi_bul(oge_id, kullanici, db)
    db.delete(oge)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
