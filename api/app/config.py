import os
from pathlib import Path

from dotenv import load_dotenv

# api/.env dosyasındaki değerleri ortam değişkenlerine yükler
load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")
JWT_GIZLI_ANAHTAR = os.getenv("JWT_GIZLI_ANAHTAR")
JWT_SURE_DAKIKA = int(os.getenv("JWT_SURE_DAKIKA", "10080"))
JWT_ALGORITMA = "HS256"

# Şifre sıfırlama kodunu göndermek için e-posta (SMTP) ayarları.
# SMTP_SUNUCU boş bırakılırsa e-posta gönderilmez; kod API'nin konsoluna yazılır (geliştirme için).
SMTP_SUNUCU = os.getenv("SMTP_SUNUCU", "")
SMTP_PORT = int(os.getenv("SMTP_PORT", "587"))
SMTP_KULLANICI = os.getenv("SMTP_KULLANICI", "")
SMTP_SIFRE = os.getenv("SMTP_SIFRE", "")
SMTP_GONDEREN = os.getenv("SMTP_GONDEREN", SMTP_KULLANICI)

# Profil ve kapak fotoğraflarının kaydedildiği klasör (api/uploads, depoya gönderilmez)
YUKLEME_KLASORU = Path(__file__).resolve().parent.parent / "uploads"

if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL tanımlı değil. api/.env dosyasını oluşturun (.env.example'a bakın).")

if not JWT_GIZLI_ANAHTAR:
    raise RuntimeError("JWT_GIZLI_ANAHTAR tanımlı değil. api/.env dosyasına ekleyin (.env.example'a bakın).")
