import calendar
from datetime import date

# Ay "2026-11" biçiminde yazılır (yıl-ay)
AY_KALIBI = r"^\d{4}-(0[1-9]|1[0-2])$"


def ayin_gunleri(ay: str) -> tuple[date, date]:
    # "2026-11" → (1 Kasım 2026, 30 Kasım 2026)
    yil, ay_no = (int(parca) for parca in ay.split("-"))
    son_gun = calendar.monthrange(yil, ay_no)[1]
    return date(yil, ay_no, 1), date(yil, ay_no, son_gun)


def bosluklari_kirp(deger: str, mesaj: str) -> str:
    deger = deger.strip()
    if not deger:
        raise ValueError(mesaj)
    return deger
