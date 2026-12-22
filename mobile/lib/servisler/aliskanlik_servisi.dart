import '../modeller/aliskanlik.dart';
import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';

// /aliskanliklar ve /aliskanlik-kayitlari uç noktalarıyla konuşur
class AliskanlikServisi {
  static Future<List<Aliskanlik>> listele(String token) async {
    final liste = await ApiServisi.getListe('/aliskanliklar', token: token);
    return [for (final json in liste) Aliskanlik.fromJson(json as Map<String, dynamic>)];
  }

  static Future<Aliskanlik> ekle(String token, Aliskanlik aliskanlik) async {
    return Aliskanlik.fromJson(await ApiServisi.post('/aliskanliklar', aliskanlik.toJson(), token: token));
  }

  static Future<Aliskanlik> guncelle(String token, Aliskanlik aliskanlik) async {
    return Aliskanlik.fromJson(
      await ApiServisi.put('/aliskanliklar/${aliskanlik.id}', aliskanlik.toJson(), token: token),
    );
  }

  static Future<void> sil(String token, int id) => ApiServisi.delete('/aliskanliklar/$id', token: token);

  // Alışkanlığın seçilen aydaki günleri ve istatistikleri (ay: "2026-12")
  static Future<AylikGorunum> aylik(String token, int aliskanlikId, String ay) async {
    return AylikGorunum.fromJson(await ApiServisi.get('/aliskanliklar/$aliskanlikId/aylik?ay=$ay', token: token));
  }

  // Tarih aralığındaki (iki uç dahil) günlük miktarlar.
  // Dönen kayıtlar (alışkanlık, gün, miktar) üçlüsüdür; kaydı olmayan günün miktarı 0'dır.
  static Future<List<(int, DateTime, int)>> kayitlar(String token, DateTime baslangic, DateTime bitis) async {
    final liste = await ApiServisi.getListe(
      '/aliskanlik-kayitlari?baslangic=${Tarih.apiBicimi(baslangic)}&bitis=${Tarih.apiBicimi(bitis)}',
      token: token,
    );
    return [
      for (final json in liste.cast<Map<String, dynamic>>())
        (json['aliskanlik_id'] as int, DateTime.parse(json['tarih'] as String), json['miktar'] as int),
    ];
  }

  // Günün miktarını yazar (0 yazılınca o günün kaydı silinir)
  static Future<void> miktarKaydet(String token, int aliskanlikId, DateTime gun, int miktar) async {
    await ApiServisi.put('/aliskanlik-kayitlari/$aliskanlikId/${Tarih.apiBicimi(gun)}', {
      'miktar': miktar,
    }, token: token);
  }
}
