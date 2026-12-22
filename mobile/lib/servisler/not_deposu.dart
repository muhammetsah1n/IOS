import 'package:flutter/foundation.dart';

import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';
import 'not_servisi.dart';

// Günlerin notlarını tutar. Gün kartındaki "Günlük not" bölümü ve Genel ekleme penceresindeki
// "Günlük not" formu aynı veriyi kullanır.
class NotDeposu extends ChangeNotifier {
  final String token;
  // Token süresi dolunca çağrılır (giriş ekranına dönmek için)
  final VoidCallback oturumDustu;

  NotDeposu({required this.token, required this.oturumDustu});

  // Anahtar: "2026-11-11" biçiminde tarih. Not yazılmamış gün için boş metin ('') tutulur.
  final Map<String, String> _notlar = {};
  final Map<String, String> _hatalar = {};
  // Süren yüklemeler; aynı gün için ikinci istek atılmaz, süren isteğin bitmesi beklenir
  final Map<String, Future<void>> _yuklenenler = {};
  bool _kapandi = false;

  // null ise o günün notu henüz yüklenmedi; '' ise o güne not yazılmadı
  String? not(DateTime gun) => _notlar[Tarih.apiBicimi(gun)];
  String? hata(DateTime gun) => _hatalar[Tarih.apiBicimi(gun)];

  // Günün notunu API'den getirir; daha önce getirildiyse yenile: true verilmedikçe tekrar istemez
  Future<void> yukle(DateTime gun, {bool yenile = false}) {
    final anahtar = Tarih.apiBicimi(gun);
    final suren = _yuklenenler[anahtar];
    if (suren != null) return suren;
    if (!yenile && _notlar.containsKey(anahtar)) return Future.value();
    return _yuklenenler[anahtar] = _getir(gun, anahtar);
  }

  Future<void> _getir(DateTime gun, String anahtar) async {
    if (_hatalar.remove(anahtar) != null) _bildir();
    try {
      _notlar[anahtar] = await _istek(() => NotServisi.getir(token, gun)) ?? '';
    } on ApiHatasi catch (hata) {
      _hatalar[anahtar] = hata.mesaj;
    } finally {
      _yuklenenler.remove(anahtar);
      _bildir();
    }
  }

  // Notu kaydeder; boş (ya da yalnızca boşluk) not silinir.
  // Değişiklik ekranda hemen görünür; API hata verirse eski haline döner.
  Future<void> kaydet(DateTime gun, String metin) async {
    final anahtar = Tarih.apiBicimi(gun);
    final eski = _notlar[anahtar];
    final bos = metin.trim().isEmpty;

    _notlar[anahtar] = bos ? '' : metin;
    _bildir();
    try {
      if (bos) {
        await _istek(() => NotServisi.sil(token, gun));
      } else {
        await _istek(() => NotServisi.kaydet(token, gun, metin));
      }
    } on ApiHatasi {
      if (eski == null) {
        _notlar.remove(anahtar);
      } else {
        _notlar[anahtar] = eski;
      }
      _bildir();
      rethrow;
    }
  }

  // Bağlantı gelince yüklenemeyen günler yeniden istenir
  void hatalilariYenile() {
    for (final gun in _hatalar.keys.toList()) {
      yukle(DateTime.parse(gun), yenile: true);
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

  // Çıkış yapıldıktan sonra yanıtı gelen istekler hata vermesin diye
  void _bildir() {
    if (!_kapandi) notifyListeners();
  }
}
