import 'package:flutter/foundation.dart';

import '../modeller/plan.dart';
import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';
import 'plan_servisi.dart';

// Günlerin planlarını ve düzenleme modunu tutar.
// Ana sayfa, günlük sayfa ve alt menüdeki + butonu aynı veriyi kullanır;
// bir yerde yapılan değişiklik diğerlerinde de hemen görünür.
class PlanDeposu extends ChangeNotifier {
  final String token;
  // Token süresi dolunca çağrılır (giriş ekranına dönmek için)
  final VoidCallback oturumDustu;

  PlanDeposu({required this.token, required this.oturumDustu});

  // Uygulamanın açıldığı gün; günler arası kaydırmada sayfalar buna göre sayılır
  final DateTime bugun = _gunBasi(DateTime.now());
  // Ekranda görünen gün; + butonu bu güne plan ekler
  late DateTime seciliGun = bugun;

  // Başka bir ekrandan (ör. aylık takvimden) bir günün açılması istendiğinde artar;
  // ana sayfa bunu dinleyip o güne geçer
  int gunIstegi = 0;

  // Anahtar: "2026-11-11" biçiminde tarih
  final Map<String, List<Plan>> _planlar = {};
  final Map<String, String> _hatalar = {};
  final Set<String> _yuklenenler = {};
  // Anahtar: "2026-11" biçiminde ay
  final Set<String> _yuklenenAylar = {};
  final Set<String> _yukluAylar = {};
  final Map<String, String> _ayHatalari = {};
  bool _kapandi = false;

  bool _duzenlemeModu = false;
  bool get duzenlemeModu => _duzenlemeModu;
  set duzenlemeModu(bool acik) {
    _duzenlemeModu = acik;
    _bildir();
  }

  // null ise o günün planları henüz yüklenmedi
  List<Plan>? planlar(DateTime gun) => _planlar[Tarih.apiBicimi(gun)];
  String? hata(DateTime gun) => _hatalar[Tarih.apiBicimi(gun)];

  // Günün planlarını API'den getirir; daha önce getirildiyse yenile: true verilmedikçe tekrar istemez
  Future<void> yukle(DateTime gun, {bool yenile = false}) async {
    final anahtar = Tarih.apiBicimi(gun);
    if (_yuklenenler.contains(anahtar)) return;
    if (!yenile && _planlar.containsKey(anahtar)) return;

    _yuklenenler.add(anahtar);
    if (_hatalar.remove(anahtar) != null) _bildir();
    try {
      _planlar[anahtar] = await _istek(() => PlanServisi.gunPlanlari(token, gun));
    } on ApiHatasi catch (hata) {
      _hatalar[anahtar] = hata.mesaj;
    } finally {
      _yuklenenler.remove(anahtar);
      _bildir();
    }
  }

  // Gün sekmesinin bu günü açmasını ister (aylık takvimde bir güne dokunulunca)
  void gunuGoster(DateTime gun) {
    seciliGun = _gunBasi(gun);
    gunIstegi++;
    _bildir();
  }

  bool ayYuklendi(DateTime ay) => _yukluAylar.contains(Tarih.ayAnahtari(ay));
  String? ayHatasi(DateTime ay) => _ayHatalari[Tarih.ayAnahtari(ay)];

  // Ayın tüm planlarını tek istekle getirir ve günlere dağıtır.
  // Böylece aylık takvimdeki günler ve gün sayfaları aynı veriyi kullanır.
  Future<void> ayYukle(DateTime ay, {bool yenile = false}) async {
    final anahtar = Tarih.ayAnahtari(ay);
    if (_yuklenenAylar.contains(anahtar)) return;
    if (!yenile && _yukluAylar.contains(anahtar)) return;

    _yuklenenAylar.add(anahtar);
    if (_ayHatalari.remove(anahtar) != null) _bildir();
    try {
      final planlar = await _istek(() => PlanServisi.ayPlanlari(token, ay));
      final gunler = <String, List<Plan>>{
        for (var gun = 1; gun <= Tarih.aydakiGunSayisi(ay); gun++)
          Tarih.apiBicimi(DateTime(ay.year, ay.month, gun)): <Plan>[],
      };
      for (final plan in planlar) {
        gunler[Tarih.apiBicimi(plan.tarih)]?.add(plan);
      }
      gunler.forEach((gun, liste) {
        _planlar[gun] = _sirala(liste);
        _hatalar.remove(gun);
      });
      _yukluAylar.add(anahtar);
    } on ApiHatasi catch (hata) {
      _ayHatalari[anahtar] = hata.mesaj;
    } finally {
      _yuklenenAylar.remove(anahtar);
      _bildir();
    }
  }

  // Düzenleme modundaki "Plan ekle": güne "Yeni plan" ekler; saati, o günün son planının bitişinden başlar
  Future<void> ekle(DateTime gun) async {
    final mevcut = planlar(gun) ?? [];
    var baslangic = '09:00';
    for (final plan in mevcut) {
      if (plan.bitis.compareTo(baslangic) > 0) baslangic = plan.bitis;
    }
    if (baslangic.compareTo('23:00') >= 0) baslangic = '09:00';

    final taslak = Plan(
      id: 0,
      tarih: gun,
      baslangic: baslangic,
      bitis: _saatEkle(baslangic, 60),
      baslik: 'Yeni plan',
      aciklama: null,
      renk: '#CFE3B4',
      tamamlandi: false,
    );
    await planEkle(taslak);
  }

  // Genel ekleme penceresindeki formdan gelen planı ekler
  Future<void> planEkle(Plan taslak) async {
    final yeni = await _istek(() => PlanServisi.ekle(token, taslak));

    // O günün planları daha önce yüklendiyse listeye eklenir;
    // yüklenmediyse gün ekrana gelince tamamı (yenisi dahil) API'den gelir
    final anahtar = Tarih.apiBicimi(yeni.tarih);
    final liste = _planlar[anahtar];
    if (liste != null) _planlar[anahtar] = _sirala([...liste, yeni]);
    _bildir();
  }

  // Değişiklik ekranda hemen görünür; API hata verirse eski haline döner
  Future<void> guncelle(Plan yeni) async {
    final anahtar = Tarih.apiBicimi(yeni.tarih);
    final eski = _bul(anahtar, yeni.id);
    if (eski == null) return;

    _degistir(anahtar, yeni);
    try {
      _degistir(anahtar, await _istek(() => PlanServisi.guncelle(token, yeni)));
    } on ApiHatasi {
      _degistir(anahtar, eski);
      rethrow;
    }
  }

  Future<void> sil(Plan plan) async {
    final anahtar = Tarih.apiBicimi(plan.tarih);
    final onceki = _planlar[anahtar];
    if (onceki == null) return;

    _planlar[anahtar] = [for (final p in onceki) if (p.id != plan.id) p];
    _bildir();
    try {
      await _istek(() => PlanServisi.sil(token, plan.id));
    } on ApiHatasi {
      _planlar[anahtar] = onceki;
      _bildir();
      rethrow;
    }
  }

  // Bağlantı gelince yüklenemeyen günler ve aylar yeniden istenir
  void hatalilariYenile() {
    for (final gun in _hatalar.keys.toList()) {
      yukle(DateTime.parse(gun), yenile: true);
    }
    for (final ay in _ayHatalari.keys.toList()) {
      ayYukle(DateTime.parse('$ay-01'), yenile: true);
    }
  }

  @override
  void dispose() {
    _kapandi = true;
    super.dispose();
  }

  // Tüm API istekleri buradan geçer: token geçersizse oturum kapatılır
  Future<T> _istek<T>(Future<T> Function() islem) async {
    try {
      return await islem();
    } on ApiHatasi catch (hata) {
      if (hata.durumKodu == 401) oturumDustu();
      rethrow;
    }
  }

  Plan? _bul(String anahtar, int planId) {
    for (final plan in _planlar[anahtar] ?? <Plan>[]) {
      if (plan.id == planId) return plan;
    }
    return null;
  }

  void _degistir(String anahtar, Plan yeni) {
    final liste = _planlar[anahtar];
    if (liste == null) return;
    _planlar[anahtar] = _sirala([for (final p in liste) p.id == yeni.id ? yeni : p]);
    _bildir();
  }

  // Çıkış yapıldıktan sonra yanıtı gelen istekler hata vermesin diye
  void _bildir() {
    if (!_kapandi) notifyListeners();
  }

  // Saatler "09:00" biçiminde olduğu için yazı olarak karşılaştırmak yeterli
  static List<Plan> _sirala(List<Plan> planlar) {
    return planlar..sort((a, b) {
      final fark = a.baslangic.compareTo(b.baslangic);
      return fark != 0 ? fark : a.id.compareTo(b.id);
    });
  }

  static String _saatEkle(String saat, int dakika) {
    final parcalar = saat.split(':');
    var toplam = int.parse(parcalar[0]) * 60 + int.parse(parcalar[1]) + dakika;
    if (toplam > 23 * 60 + 59) toplam = 23 * 60 + 59;
    final s = (toplam ~/ 60).toString().padLeft(2, '0');
    final d = (toplam % 60).toString().padLeft(2, '0');
    return '$s:$d';
  }

  static DateTime _gunBasi(DateTime an) => DateTime(an.year, an.month, an.day);
}
