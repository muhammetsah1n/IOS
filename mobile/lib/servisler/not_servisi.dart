import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';

// /gunluk-notlar uç noktalarıyla konuşur. Her güne en fazla bir not yazılır.
class NotServisi {
  // Günün notu; not yazılmadıysa null
  static Future<String?> getir(String token, DateTime gun) async {
    final yanit = await ApiServisi.getVeyaBos('/gunluk-notlar?tarih=${Tarih.apiBicimi(gun)}', token: token);
    return yanit?['metin'] as String?;
  }

  // Günün notunu yazar ya da değiştirir
  static Future<String> kaydet(String token, DateTime gun, String metin) async {
    final json = await ApiServisi.put('/gunluk-notlar/${Tarih.apiBicimi(gun)}', {'metin': metin}, token: token);
    return json['metin'] as String;
  }

  static Future<void> sil(String token, DateTime gun) {
    return ApiServisi.delete('/gunluk-notlar/${Tarih.apiBicimi(gun)}', token: token);
  }
}
