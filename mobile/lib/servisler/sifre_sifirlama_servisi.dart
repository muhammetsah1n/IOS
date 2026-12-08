import 'api_servisi.dart';

// Şifremi unuttum akışı (giriş yapmadan): e-postaya kod gönder → kodu doğrula → yeni şifre
class SifreSifirlamaServisi {
  static const _yol = '/auth/sifre-sifirlama';

  static Future<void> kodGonder(String ePosta) {
    return ApiServisi.post('$_yol/kod', {'e_posta': ePosta});
  }

  // Kod yanlışsa ya da süresi dolduysa ApiHatasi fırlatır
  static Future<void> koduDogrula(String ePosta, String kod) {
    return ApiServisi.post('$_yol/dogrula', {'e_posta': ePosta, 'kod': kod});
  }

  static Future<void> yeniSifreBelirle(String ePosta, String kod, String yeniSifre) {
    return ApiServisi.post('$_yol/yeni-sifre', {'e_posta': ePosta, 'kod': kod, 'yeni_sifre': yeniSifre});
  }
}
