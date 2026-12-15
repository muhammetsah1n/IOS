import 'package:flutter/foundation.dart';

import '../modeller/aliskanlik.dart';
import '../yardimcilar/tarih.dart';
import 'aliskanlik_servisi.dart';
import 'api_servisi.dart';

// Alışkanlıkları ve günlük miktarlarını tutar. Alışkanlıklar sekmesi, gün kartındaki
// "Alışkanlıklar" bölümü ve Genel ekleme penceresi aynı veriyi kullanır;
// birinde yapılan değişiklik diğerlerinde de hemen görünür.
class AliskanlikDeposu extends ChangeNotifier {
  final String token;
  // Token süresi dolunca çağrılır (giriş ekranına dönmek için)
  final VoidCallback oturumDustu;

  AliskanlikDeposu({required this.token, required this.oturumDustu});

  // Alışkanlıklar sekmesindeki "Bugün" ve haftalık görünüm bu güne göre çizilir
  final DateTime bugun = Tarih.gunEkle(DateTime.now(), 0);

  List<Aliskanlik>? _aliskanliklar;
  String? _listeHatasi;
  Future<void>? _listeYukleniyor;

  // Günlük miktarlar; anahtar "alışkanlık|2026-12-15". Kaydı olmayan günün miktarı 0'dır.
  final Map<String, int> _miktarlar = {};
  // Sunucuya kaydedildiği bilinen son miktarlar (kayıt hata verirse bunlara dönülür)
  final Map<String, int> _onayli = {};
  // Miktarları yüklenmiş günler ("2026-12-15") ve yüklenemeyen günlerin hata mesajları
  final Set<String> _yuklenenGunler = {};
  final Map<String, String> _gunHatalari = {};
  // Süren yüklemeler (anahtar: "baslangic|bitis"); aynı aralık için ikinci istek atılmaz
  final Map<String, Future<void>> _yuklenenAraliklar = {};
  // Miktarı gönderilmekte olan anahtarlar
  final Set<String> _gonderilenler = {};
  bool _kapandi = false;

  // null ise alışkanlıklar henüz yüklenmedi
  List<Aliskanlik>? get aliskanliklar => _aliskanliklar;
  String? get listeHatasi => _listeHatasi;

  bool gunYuklendi(DateTime gun) => _yuklenenGunler.contains(Tarih.apiBicimi(gun));
  String? gunHatasi(DateTime gun) => _gunHatalari[Tarih.apiBicimi(gun)];

  int miktar(int aliskanlikId, DateTime gun) => _miktarlar[_anahtar(aliskanlikId, gun)] ?? 0;

  static String _anahtar(int aliskanlikId, DateTime gun) => '$aliskanlikId|${Tarih.apiBicimi(gun)}';

  // Alışkanlık listesini getirir; daha önce getirildiyse yenile: true verilmedikçe tekrar istemez
  Future<void> yukle({bool yenile = false}) {
    final suren = _listeYukleniyor;
    if (suren != null) return suren;
    if (!yenile && _aliskanliklar != null) return Future.value();
    return _listeYukleniyor = _listeyiGetir();
  }

  Future<void> _listeyiGetir() async {
    if (_listeHatasi != null) {
      _listeHatasi = null;
      _bildir();
    }
    try {
      _aliskanliklar = await _istek(() => AliskanlikServisi.listele(token));
    } on ApiHatasi catch (hata) {
      _listeHatasi = hata.mesaj;
    } finally {
      _listeYukleniyor = null;
      _bildir();
    }
  }

  // Tarih aralığındaki günlerin miktarlarını getirir (gün kartı için tek gün, Alışkanlıklar sekmesi için hafta)
  Future<void> gunleriYukle(DateTime baslangic, DateTime bitis, {bool yenile = false}) {
    final aralik = '${Tarih.apiBicimi(baslangic)}|${Tarih.apiBicimi(bitis)}';
    final suren = _yuklenenAraliklar[aralik];
    if (suren != null) return suren;
    final gunler = [
      for (var i = 0; i <= Tarih.gunFarki(bitis, baslangic); i++) Tarih.apiBicimi(Tarih.gunEkle(baslangic, i)),
    ];
    if (!yenile && gunler.every(_yuklenenGunler.contains)) return Future.value();
    return _yuklenenAraliklar[aralik] = _gunleriGetir(baslangic, bitis, gunler, aralik);
  }

  Future<void> _gunleriGetir(DateTime baslangic, DateTime bitis, List<String> gunler, String aralik) async {
    if (gunler.any((g) => _gunHatalari.remove(g) != null)) _bildir();
    try {
      final kayitlar = await _istek(() => AliskanlikServisi.kayitlar(token, baslangic, bitis));
      // Aralıktaki eski değerler silinir; kaydı olmayan gün 0 sayılır.
      // Gönderilmekte olan miktarlara dokunulmaz (ekranda kullanıcının son yazdığı kalsın).
      bool gonderiliyor(String anahtar) => _gonderilenler.contains(anahtar);
      _miktarlar.removeWhere((a, _) => gunler.contains(a.split('|').last) && !gonderiliyor(a));
      _onayli.removeWhere((a, _) => gunler.contains(a.split('|').last) && !gonderiliyor(a));
      for (final (id, gun, miktar) in kayitlar) {
        final anahtar = _anahtar(id, gun);
        if (gonderiliyor(anahtar)) continue;
        _miktarlar[anahtar] = miktar;
        _onayli[anahtar] = miktar;
      }
      _yuklenenGunler.addAll(gunler);
    } on ApiHatasi catch (hata) {
      for (final g in gunler) {
        _gunHatalari[g] = hata.mesaj;
      }
    } finally {
      _yuklenenAraliklar.remove(aralik);
      _bildir();
    }
  }

  // Günün miktarını değiştirir (+ / − ya da sayı yazarak).
  // Ekranda hemen görünür; art arda basılırsa istekler sırayla gider ve en son değer kaydedilir.
  // API hata verirse sunucudaki son değere dönülür ve hata fırlatılır.
  Future<void> miktarAyarla(int aliskanlikId, DateTime gun, int miktar) async {
    final anahtar = _anahtar(aliskanlikId, gun);
    _miktarlar[anahtar] = miktar < 0 ? 0 : miktar;
    _bildir();
    // Bu anahtar için zaten gönderim sürüyorsa yeni değer onun sonunda gönderilir
    if (!_gonderilenler.add(anahtar)) return;
    try {
      while (true) {
        final gonderilen = _miktarlar[anahtar] ?? 0;
        await _istek(() => AliskanlikServisi.miktarKaydet(token, aliskanlikId, gun, gonderilen));
        _onayli[anahtar] = gonderilen;
        if ((_miktarlar[anahtar] ?? 0) == gonderilen) break;
      }
    } on ApiHatasi {
      _miktarlar[anahtar] = _onayli[anahtar] ?? 0;
      _bildir();
      rethrow;
    } finally {
      _gonderilenler.remove(anahtar);
    }
  }

  Future<Aliskanlik> aliskanlikEkle(Aliskanlik aliskanlik) async {
    final eklenen = await _istek(() => AliskanlikServisi.ekle(token, aliskanlik));
    _aliskanliklar = [...?_aliskanliklar, eklenen];
    _bildir();
    return eklenen;
  }

  // Emoji, ad, hedef ya da birim değişir; ekranda hemen görünür, hata olursa eski haline döner
  Future<void> aliskanlikGuncelle(Aliskanlik yeni) async {
    final eski = _aliskanliklar?.firstWhere((a) => a.id == yeni.id);
    _degistir(yeni.id, yeni);
    try {
      final kaydedilen = await _istek(() => AliskanlikServisi.guncelle(token, yeni));
      _degistir(yeni.id, kaydedilen);
    } on ApiHatasi {
      if (eski != null) _degistir(yeni.id, eski);
      rethrow;
    }
  }

  void _degistir(int id, Aliskanlik yeni) {
    _aliskanliklar = [for (final a in _aliskanliklar ?? const <Aliskanlik>[]) a.id == id ? yeni : a];
    _bildir();
  }

  // Alışkanlık ve tüm günlük miktarları silinir; hata olursa listeye geri konur
  Future<void> aliskanlikSil(int id) async {
    final liste = _aliskanliklar ?? const <Aliskanlik>[];
    final sira = liste.indexWhere((a) => a.id == id);
    if (sira < 0) return;
    final silinen = liste[sira];
    _aliskanliklar = [...liste]..removeAt(sira);
    _bildir();
    try {
      await _istek(() => AliskanlikServisi.sil(token, id));
      _miktarlar.removeWhere((a, _) => a.startsWith('$id|'));
      _onayli.removeWhere((a, _) => a.startsWith('$id|'));
    } on ApiHatasi {
      _aliskanliklar = [...?_aliskanliklar]..insert(sira.clamp(0, _aliskanliklar?.length ?? 0), silinen);
      _bildir();
      rethrow;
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
