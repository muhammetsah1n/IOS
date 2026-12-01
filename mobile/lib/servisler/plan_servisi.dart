import '../modeller/plan.dart';
import '../yardimcilar/tarih.dart';
import 'api_servisi.dart';

// /plans uç noktalarıyla konuşur
class PlanServisi {
  static Future<List<Plan>> gunPlanlari(String token, DateTime gun) async {
    final liste = await ApiServisi.getListe('/plans?tarih=${Tarih.apiBicimi(gun)}', token: token);
    return liste.map((json) => Plan.fromJson(json as Map<String, dynamic>)).toList();
  }

  // Seçilen ayın tüm planları (aylık takvim için)
  static Future<List<Plan>> ayPlanlari(String token, DateTime ay) async {
    final liste = await ApiServisi.getListe('/plans/aylik?ay=${Tarih.ayAnahtari(ay)}', token: token);
    return liste.map((json) => Plan.fromJson(json as Map<String, dynamic>)).toList();
  }

  // taslak.id kullanılmaz; planın numarasını veritabanı verir
  static Future<Plan> ekle(String token, Plan taslak) async {
    final json = await ApiServisi.post('/plans', taslak.toJson(), token: token);
    return Plan.fromJson(json);
  }

  static Future<Plan> guncelle(String token, Plan plan) async {
    final json = await ApiServisi.put('/plans/${plan.id}', plan.toJson(), token: token);
    return Plan.fromJson(json);
  }

  static Future<void> sil(String token, int planId) {
    return ApiServisi.delete('/plans/$planId', token: token);
  }
}
