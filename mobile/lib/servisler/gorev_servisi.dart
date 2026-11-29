import '../modeller/gorev.dart';
import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';

// /gorev-gruplari ve /gorevler uç noktalarıyla konuşur
class GorevServisi {
  // Günün grupları ve o haftanın "Haftalık yapılacaklar" grubu
  static Future<List<GorevGrubu>> gunGruplari(String token, DateTime gun) async {
    final liste = await ApiServisi.getListe('/gorev-gruplari?tarih=${Tarih.apiBicimi(gun)}', token: token);
    return liste.map((json) => GorevGrubu.fromJson(json as Map<String, dynamic>)).toList();
  }

  static Future<GorevGrubu> grupEkle(String token, DateTime gun, String ad) async {
    final json = await ApiServisi.post('/gorev-gruplari', {'tarih': Tarih.apiBicimi(gun), 'ad': ad}, token: token);
    return GorevGrubu.fromJson(json);
  }

  static Future<GorevGrubu> grupAdiniDegistir(String token, int grupId, String ad) async {
    final json = await ApiServisi.put('/gorev-gruplari/$grupId', {'ad': ad}, token: token);
    return GorevGrubu.fromJson(json);
  }

  static Future<void> grupSil(String token, int grupId) {
    return ApiServisi.delete('/gorev-gruplari/$grupId', token: token);
  }

  // grupId verilirse o gruba; verilmezse günün grupsuz görevlerine ya da (haftalik) o haftaya eklenir
  static Future<Gorev> gorevEkle(
    String token, {
    required String metin,
    int? grupId,
    DateTime? gun,
    bool haftalik = false,
  }) async {
    final govde = <String, dynamic>{
      'metin': metin,
      'grup_id': ?grupId,
      if (gun != null) 'tarih': Tarih.apiBicimi(gun),
      'tur': haftalik ? 'haftalik' : 'gunluk',
    };
    return Gorev.fromJson(await ApiServisi.post('/gorevler', govde, token: token));
  }

  static Future<Gorev> gorevGuncelle(String token, Gorev gorev) async {
    return Gorev.fromJson(await ApiServisi.put('/gorevler/${gorev.id}', gorev.toJson(), token: token));
  }

  static Future<void> gorevSil(String token, int gorevId) {
    return ApiServisi.delete('/gorevler/$gorevId', token: token);
  }
}
