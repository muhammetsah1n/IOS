// Türkçe gün/ay adları ve API'nin beklediği tarih biçimi
class Tarih {
  // DateTime.weekday: 1 = Pazartesi ... 7 = Pazar
  static const _gunler = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
  static const _aylar = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  static String gunAdi(DateTime tarih) => _gunler[tarih.weekday - 1];

  // Ör. "Pzt", "Sal" (haftalık gün seçici için)
  static String kisaGunAdi(DateTime tarih) =>
      const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][tarih.weekday - 1];

  static String ayAdi(DateTime tarih) => _aylar[tarih.month - 1];

  // Günün içinde bulunduğu haftanın pazartesisi
  static DateTime haftaBasi(DateTime tarih) => gunEkle(tarih, 1 - tarih.weekday);

  // Ör. "9 – 15 Kasım" ya da ay değişiyorsa "27 Ekim – 2 Kasım"
  static String haftaAraligi(DateTime pazartesi) {
    final pazar = gunEkle(pazartesi, 6);
    final ilk = pazartesi.month == pazar.month ? '${pazartesi.day}' : '${pazartesi.day} ${ayAdi(pazartesi)}';
    return '$ilk – ${pazar.day} ${ayAdi(pazar)}';
  }

  // Ör. "Kasım 2026"
  static String ayYil(DateTime tarih) => '${_aylar[tarih.month - 1]} ${tarih.year}';

  // API'nin ay biçimi: "2026-11" (aylık planlar ve listeler için)
  static String ayAnahtari(DateTime tarih) => '${tarih.year}-${tarih.month.toString().padLeft(2, '0')}';

  // İki tarih arasındaki ay farkı (gün önemsizdir): Kasım 2026 - Eylül 2026 = 2
  static int ayFarki(DateTime ay, DateTime referans) => (ay.year - referans.year) * 12 + ay.month - referans.month;

  // Ayın gün sayısı; bir sonraki ayın 0. günü bu ayın son günüdür
  static int aydakiGunSayisi(DateTime ay) => DateTime(ay.year, ay.month + 1, 0).day;

  // API tarihleri "2026-11-03" biçiminde ister
  static String apiBicimi(DateTime tarih) {
    final ay = tarih.month.toString().padLeft(2, '0');
    final gun = tarih.day.toString().padLeft(2, '0');
    return '${tarih.year}-$ay-$gun';
  }

  // Güne gün ekler/çıkarır. Saat 00:00'da kalır; ay ve yıl geçişlerini DateTime kendisi düzeltir (31 Ekim + 1 = 1 Kasım)
  static DateTime gunEkle(DateTime gun, int fark) => DateTime(gun.year, gun.month, gun.day + fark);

  // İki gün arasındaki gün sayısı. Yaz saati geçişinde bir gün 23 saat sürebildiği için UTC ile hesaplanır
  static int gunFarki(DateTime gun, DateTime referans) {
    final a = DateTime.utc(gun.year, gun.month, gun.day);
    final b = DateTime.utc(referans.year, referans.month, referans.day);
    return a.difference(b).inDays;
  }

  static String selamlama(DateTime simdi) {
    final saat = simdi.hour;
    if (saat >= 5 && saat < 12) return 'Günaydın';
    if (saat >= 12 && saat < 18) return 'İyi günler';
    if (saat >= 18 && saat < 22) return 'İyi akşamlar';
    return 'İyi geceler';
  }
}
