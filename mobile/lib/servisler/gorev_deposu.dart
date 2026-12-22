import 'package:flutter/foundation.dart';

import '../modeller/gorev.dart';
import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';
import 'gorev_servisi.dart';

// Günlerin yapılacaklarını (görev grupları ve görevler) ve Yapılacaklar bölümünün düzenleme modunu tutar.
// Haftalık yapılacaklar haftanın pazartesisine göre ayrı tutulur; böylece bir gün işaretlenen
// haftalık görev, o haftanın diğer günlerinde de hemen işaretli görünür.
class GorevDeposu extends ChangeNotifier {
  final String token;
  // Token süresi dolunca çağrılır (giriş ekranına dönmek için)
  final VoidCallback oturumDustu;

  GorevDeposu({required this.token, required this.oturumDustu});

  // Anahtar: "2026-11-11" biçiminde tarih. Haftalıkta anahtar haftanın pazartesisidir.
  final Map<String, List<GorevGrubu>> _gunluk = {};
  final Map<String, GorevGrubu?> _haftalik = {};
  final Map<String, String> _hatalar = {};
  final Set<String> _yuklenenler = {};
  bool _kapandi = false;

  bool _duzenlemeModu = false;
  bool get duzenlemeModu => _duzenlemeModu;
  set duzenlemeModu(bool acik) {
    _duzenlemeModu = acik;
    if (!acik) yeniEklenenId = null;
    _bildir();
  }

  // Düzenleme modunda yeni eklenen grup ya da görev; yazı alanı açılınca hemen yazılabilsin diye
  int? yeniEklenenId;

  // null ise o günün yapılacakları henüz yüklenmedi.
  // Sıra: adı olan gruplar (eklenme sırasıyla), en sonda grupsuz görevler.
  List<GorevGrubu>? gunGruplari(DateTime gun) => _gunluk[Tarih.apiBicimi(gun)];

  // O haftanın "Haftalık yapılacaklar" grubu; henüz görev eklenmediyse null
  GorevGrubu? haftalikGrup(DateTime gun) => _haftalik[_haftaAnahtari(gun)];

  String? hata(DateTime gun) => _hatalar[Tarih.apiBicimi(gun)];

  Future<void> yukle(DateTime gun, {bool yenile = false}) async {
    final anahtar = Tarih.apiBicimi(gun);
    if (_yuklenenler.contains(anahtar)) return;
    if (!yenile && _gunluk.containsKey(anahtar)) return;

    _yuklenenler.add(anahtar);
    if (_hatalar.remove(anahtar) != null) _bildir();
    try {
      final gruplar = await _istek(() => GorevServisi.gunGruplari(token, gun));
      _gunluk[anahtar] = _sirala([for (final g in gruplar) if (!g.haftalik) g]);
      final haftalik = gruplar.where((g) => g.haftalik);
      _haftalik[_haftaAnahtari(gun)] = haftalik.isEmpty ? null : haftalik.first;
    } on ApiHatasi catch (hata) {
      _hatalar[anahtar] = hata.mesaj;
    } finally {
      _yuklenenler.remove(anahtar);
      _bildir();
    }
  }

  // ---------- Gruplar ----------

  Future<GorevGrubu> grupEkle(DateTime gun, String ad, {bool duzenlemede = false}) async {
    final grup = await _istek(() => GorevServisi.grupEkle(token, gun, ad));
    final anahtar = Tarih.apiBicimi(gun);
    final liste = _gunluk[anahtar];
    if (liste != null) _gunluk[anahtar] = _sirala([...liste, grup]);
    if (duzenlemede) yeniEklenenId = grup.id;
    _bildir();
    return grup;
  }

  // Ad ekranda hemen değişir; API hata verirse eski haline döner
  Future<void> grupAdiniDegistir(GorevGrubu grup, String ad) async {
    final eskiAd = grup.ad;
    _grubuDegistir(grup.id, (g) => g.copyWith(ad: ad));
    try {
      await _istek(() => GorevServisi.grupAdiniDegistir(token, grup.id, ad));
    } on ApiHatasi {
      _grubuDegistir(grup.id, (g) => g.copyWith(ad: eskiAd));
      rethrow;
    }
  }

  // Grup görevleriyle birlikte silinir
  Future<void> grupSil(GorevGrubu grup) async {
    _grubuDegistir(grup.id, (_) => null);
    try {
      await _istek(() => GorevServisi.grupSil(token, grup.id));
    } on ApiHatasi {
      await yukle(grup.tarih, yenile: true);
      rethrow;
    }
  }

  // ---------- Görevler ----------

  // grupId verilirse o gruba; verilmezse günün grupsuz görevlerine ya da (haftalik) o haftaya eklenir
  Future<Gorev> gorevEkle({
    required String metin,
    required DateTime gun,
    int? grupId,
    bool haftalik = false,
    bool duzenlemede = false,
  }) async {
    final gorev = await _istek(
      () => GorevServisi.gorevEkle(token, metin: metin, grupId: grupId, gun: gun, haftalik: haftalik),
    );

    final bulundu = _grubuDegistir(gorev.grupId, (g) => g.copyWith(gorevler: [...g.gorevler, gorev]));
    if (!bulundu) {
      // Grupsuz görevlerin ya da haftalık yapılacakların grubunu API ilk görevle birlikte açtı.
      // O gün/hafta daha önce yüklendiyse grubu buraya da ekliyoruz; yüklenmediyse gün açılınca gelir.
      final yeniGrup = GorevGrubu(
        id: gorev.grupId,
        tarih: haftalik ? Tarih.haftaBasi(gun) : gun,
        ad: null,
        haftalik: haftalik,
        gorevler: [gorev],
      );
      final anahtar = Tarih.apiBicimi(gun);
      if (haftalik) {
        if (_haftalik.containsKey(_haftaAnahtari(gun))) _haftalik[_haftaAnahtari(gun)] = yeniGrup;
      } else if (_gunluk[anahtar] != null) {
        _gunluk[anahtar] = _sirala([..._gunluk[anahtar]!, yeniGrup]);
      }
    }
    if (duzenlemede) yeniEklenenId = gorev.id;
    _bildir();
    return gorev;
  }

  // Değişiklik (metin ya da tamamlandı işareti) ekranda hemen görünür; API hata verirse eski haline döner
  Future<void> gorevGuncelle(Gorev yeni) async {
    final eski = _gorevBul(yeni.grupId, yeni.id);
    if (eski == null) return;

    _gorevuDegistir(yeni);
    try {
      _gorevuDegistir(await _istek(() => GorevServisi.gorevGuncelle(token, yeni)));
    } on ApiHatasi {
      _gorevuDegistir(eski);
      rethrow;
    }
  }

  Future<void> gorevSil(Gorev gorev) async {
    GorevGrubu? grubu;
    _grubuDegistir(gorev.grupId, (g) {
      grubu = g;
      final kalan = [for (final x in g.gorevler) if (x.id != gorev.id) x];
      // API de boş kalan grupsuz/haftalık grubu siler; burada da kaldırıyoruz
      if (g.ad == null && kalan.isEmpty) return null;
      return g.copyWith(gorevler: kalan);
    });
    try {
      await _istek(() => GorevServisi.gorevSil(token, gorev.id));
    } on ApiHatasi {
      if (grubu != null) await yukle(grubu!.tarih, yenile: true);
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

  // ---------- Yardımcılar ----------

  // Tüm API istekleri buradan geçer: token geçersizse oturum kapatılır
  Future<T> _istek<T>(Future<T> Function() islem) async {
    try {
      return await islem();
    } on ApiHatasi catch (hata) {
      if (hata.durumKodu == 401) oturumDustu();
      rethrow;
    }
  }

  // Grubu tüm günlerde ve haftalarda bulup değiştirir; degistir null dönerse grup kaldırılır.
  // Grup bulunduysa true döner.
  bool _grubuDegistir(int grupId, GorevGrubu? Function(GorevGrubu) degistir) {
    var bulundu = false;
    for (final anahtar in _gunluk.keys.toList()) {
      final liste = _gunluk[anahtar]!;
      if (!liste.any((g) => g.id == grupId)) continue;
      bulundu = true;
      _gunluk[anahtar] = [
        for (final g in liste)
          if (g.id != grupId) g else ?degistir(g),
      ];
    }
    for (final anahtar in _haftalik.keys.toList()) {
      final grup = _haftalik[anahtar];
      if (grup == null || grup.id != grupId) continue;
      bulundu = true;
      _haftalik[anahtar] = degistir(grup);
    }
    if (bulundu) _bildir();
    return bulundu;
  }

  Gorev? _gorevBul(int grupId, int gorevId) {
    final gruplar = [for (final l in _gunluk.values) ...l, for (final g in _haftalik.values) ?g];
    for (final grup in gruplar) {
      if (grup.id != grupId) continue;
      for (final gorev in grup.gorevler) {
        if (gorev.id == gorevId) return gorev;
      }
    }
    return null;
  }

  void _gorevuDegistir(Gorev yeni) {
    _grubuDegistir(
      yeni.grupId,
      (g) => g.copyWith(gorevler: [for (final x in g.gorevler) x.id == yeni.id ? yeni : x]),
    );
  }

  // Çıkış yapıldıktan sonra yanıtı gelen istekler hata vermesin diye
  void _bildir() {
    if (!_kapandi) notifyListeners();
  }

  // Adı olan gruplar önce (eklenme sırasıyla), grupsuz görevler en sonda
  static List<GorevGrubu> _sirala(List<GorevGrubu> gruplar) {
    return gruplar..sort((a, b) {
      if (a.grupsuz != b.grupsuz) return a.grupsuz ? 1 : -1;
      return a.id.compareTo(b.id);
    });
  }

  static String _haftaAnahtari(DateTime gun) => Tarih.apiBicimi(Tarih.haftaBasi(gun));
}
