import '../modeller/kullanici.dart';
import 'api_servisi.dart';

// /profil uç noktalarıyla konuşur. Güncelleme yapan istekler kullanıcının son hâlini döndürür.
class ProfilServisi {
  static Future<Kullanici> kullaniciAdiniGuncelle(String token, String kullaniciAdi) async {
    final json = await ApiServisi.patch('/profil', {'kullanici_adi': kullaniciAdi}, token: token);
    return Kullanici.fromJson(json);
  }

  static Future<Kullanici> ePostayiGuncelle(String token, String ePosta) async {
    final json = await ApiServisi.patch('/profil', {'e_posta': ePosta}, token: token);
    return Kullanici.fromJson(json);
  }

  static Future<void> sifreyiDegistir(String token, {required String eskiSifre, required String yeniSifre}) {
    return ApiServisi.put('/profil/sifre', {'eski_sifre': eskiSifre, 'yeni_sifre': yeniSifre}, token: token);
  }

  // tur: "profil" ya da "kapak"; baytlar kırpılmış PNG fotoğraf
  static Future<Kullanici> fotoYukle(String token, String tur, List<int> baytlar) async {
    final json = await ApiServisi.dosyaYukle(
      '/profil/$tur-foto',
      alan: 'foto',
      baytlar: baytlar,
      dosyaAdi: '$tur.png',
      token: token,
    );
    return Kullanici.fromJson(json);
  }
}
