from fastapi import Depends, FastAPI
from fastapi.staticfiles import StaticFiles
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import YUKLEME_KLASORU
from app.database import get_db
from app.routers import (
    aliskanliklar,
    auth,
    gorevler,
    gunluk_notlar,
    listeler,
    planlar,
    profil,
    sifre_sifirlama,
    yonetim,
)

app = FastAPI(title="Quick-TicK API", version="0.9.0")

app.include_router(auth.router)
app.include_router(sifre_sifirlama.router)
app.include_router(profil.router)
app.include_router(planlar.router)
app.include_router(gorevler.grup_router)
app.include_router(gorevler.gorev_router)
app.include_router(listeler.liste_router)
app.include_router(listeler.oge_router)
app.include_router(gunluk_notlar.router)
app.include_router(aliskanliklar.aliskanlik_router)
app.include_router(aliskanliklar.kayit_router)
app.include_router(yonetim.router)

# Yüklenen profil ve kapak fotoğrafları /uploads/... adresinden okunur
YUKLEME_KLASORU.mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=YUKLEME_KLASORU), name="uploads")


@app.get("/")
def kok():
    return {"mesaj": "Quick-TicK API çalışıyor. Swagger için /docs adresine gidin."}


@app.get("/saglik")
def saglik(db: Session = Depends(get_db)):
    # Veritabanı bağlantısını test eder
    db.execute(text("SELECT 1"))
    return {"durum": "ok", "veritabani": "bağlı"}
