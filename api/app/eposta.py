import logging
import smtplib
from email.message import EmailMessage

from app.config import SMTP_GONDEREN, SMTP_KULLANICI, SMTP_PORT, SMTP_SIFRE, SMTP_SUNUCU

# uvicorn'un konsoluna yazılır
gunluk = logging.getLogger("uvicorn.error")


def sifirlama_kodu_gonder(e_posta: str, kod: str, gecerlilik_dakika: int) -> None:
    # SMTP ayarlanmadıysa (geliştirme ortamı) kod e-posta yerine konsola yazılır
    if not SMTP_SUNUCU:
        gunluk.warning("SMTP ayarlı değil. %s için şifre sıfırlama kodu: %s", e_posta, kod)
        return

    mesaj = EmailMessage()
    mesaj["Subject"] = "Quick-TicK şifre sıfırlama kodun"
    mesaj["From"] = SMTP_GONDEREN
    mesaj["To"] = e_posta
    mesaj.set_content(
        f"Merhaba,\n\n"
        f"Quick-TicK şifreni yenilemek için kodun: {kod}\n\n"
        f"Kod {gecerlilik_dakika} dakika geçerlidir. Bu isteği sen yapmadıysan bu e-postayı görmezden gelebilirsin.\n"
    )

    try:
        # 465 doğrudan şifreli bağlantı, 587 ise STARTTLS ile şifrelenen bağlantıdır
        if SMTP_PORT == 465:
            sunucu = smtplib.SMTP_SSL(SMTP_SUNUCU, SMTP_PORT, timeout=15)
        else:
            sunucu = smtplib.SMTP(SMTP_SUNUCU, SMTP_PORT, timeout=15)
            sunucu.starttls()
        with sunucu:
            if SMTP_KULLANICI:
                sunucu.login(SMTP_KULLANICI, SMTP_SIFRE)
            sunucu.send_message(mesaj)
    except (smtplib.SMTPException, OSError):
        # Gönderim arka planda yapıldığı için hata kullanıcıya dönmez; konsola yazılır
        gunluk.exception("Şifre sıfırlama e-postası %s adresine gönderilemedi.", e_posta)
