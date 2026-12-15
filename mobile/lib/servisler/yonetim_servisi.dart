import '../modeller/kullanici.dart';
import 'api_servisi.dart';

// /yonetim/kullanicilar uç noktalarıyla konuşur. Yalnızca yönetici kullanabilir; diğerleri 403 alır.
class YonetimServisi {
  static Future<List<Kullanici>> kullanicilar(String token) async {
    final liste = await ApiServisi.getListe('/yonetim/kullanicilar', token: token);
    return [for (final json in liste) Kullanici.fromJson(json as Map<String, dynamic>)];
  }

  // rol: 'admin' ya da 'kullanici'
  static Future<Kullanici> rolDegistir(String token, int kullaniciId, String rol) async {
    return Kullanici.fromJson(
      await ApiServisi.patch('/yonetim/kullanicilar/$kullaniciId/rol', {'rol': rol}, token: token),
    );
  }

  static Future<void> sil(String token, int kullaniciId) {
    return ApiServisi.delete('/yonetim/kullanicilar/$kullaniciId', token: token);
  }
}
