import 'package:flutter/foundation.dart';

import '../modeller/liste.dart';
import 'api_servisi.dart';
import 'liste_servisi.dart';

// Aylık görünümdeki listeleri (İzlediklerim, Okuduklarım, kullanıcının açtığı listeler) aylara göre tutar
class ListeDeposu extends ChangeNotifier {
  final String token;
  // Token süresi dolunca çağrılır (giriş ekranına dönmek için)
  final VoidCallback oturumDustu;

  ListeDeposu({required this.token, required this.oturumDustu});

  // Anahtar: "2026-11" biçiminde ay
  final Map<String, List<Liste>> _listeler = {};
  final Map<String, String> _hatalar = {};
  final Set<String> _yuklenenler = {};
  bool _kapandi = false;

  // null ise o ayın listeleri henüz yüklenmedi
  List<Liste>? listeler(String ay) => _listeler[ay];
  String? hata(String ay) => _hatalar[ay];

  Future<void> yukle(String ay, {bool yenile = false}) async {
    if (_yuklenenler.contains(ay)) return;
    if (!yenile && _listeler.containsKey(ay)) return;

    _yuklenenler.add(ay);
    if (_hatalar.remove(ay) != null) _bildir();
    try {
      _listeler[ay] = await _istek(() => ListeServisi.ayinListeleri(token, ay));
    } on ApiHatasi catch (hata) {
      _hatalar[ay] = hata.mesaj;
    } finally {
      _yuklenenler.remove(ay);
      _bildir();
    }
  }

  // "Yeni liste oluştur": liste ayın listelerinin sonuna eklenir
  Future<Liste> listeOlustur({required String ay, required String ad, required String renk}) async {
    final liste = await _istek(() => ListeServisi.olustur(token, ay: ay, ad: ad, renk: renk));
    final mevcut = _listeler[ay];
    if (mevcut != null) _listeler[ay] = [...mevcut, liste];
    _bildir();
    return liste;
  }

  // Liste öğeleriyle birlikte silinir (İzlediklerim ve Okuduklarım silinemez)
  Future<void> listeSil(Liste liste) async {
    final onceki = _listeler[liste.ay];
    if (onceki == null) return;
    _listeler[liste.ay] = [for (final l in onceki) if (l.id != liste.id) l];
    _bildir();
    try {
      await _istek(() => ListeServisi.sil(token, liste.id));
    } on ApiHatasi {
      _listeler[liste.ay] = onceki;
      _bildir();
      rethrow;
    }
  }

  Future<void> ogeEkle(Liste liste, String baslik) async {
    final oge = await _istek(() => ListeServisi.ogeEkle(token, liste.id, baslik));
    _listeyiDegistir(liste.ay, liste.id, (l) => l.copyWith(ogeler: [...l.ogeler, oge]));
  }

  // Öğe ekrandan hemen kalkar; API hata verirse geri gelir
  Future<void> ogeSil(Liste liste, ListeOgesi oge) async {
    final onceki = _listeler[liste.ay];
    _listeyiDegistir(liste.ay, liste.id, (l) => l.copyWith(ogeler: [for (final o in l.ogeler) if (o.id != oge.id) o]));
    try {
      await _istek(() => ListeServisi.ogeSil(token, oge.id));
    } on ApiHatasi {
      if (onceki != null) _listeler[liste.ay] = onceki;
      _bildir();
      rethrow;
    }
  }

  // Bağlantı gelince yüklenemeyen aylar yeniden istenir
  void hatalilariYenile() {
    for (final ay in _hatalar.keys.toList()) {
      yukle(ay, yenile: true);
    }
  }

  @override
  void dispose() {
    _kapandi = true;
    super.dispose();
  }

  void _listeyiDegistir(String ay, int listeId, Liste Function(Liste) degistir) {
    final liste = _listeler[ay];
    if (liste == null) return;
    _listeler[ay] = [for (final l in liste) l.id == listeId ? degistir(l) : l];
    _bildir();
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
