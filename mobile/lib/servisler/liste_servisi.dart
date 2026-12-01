import '../modeller/liste.dart';
import 'api_servisi.dart';

// /listeler ve /liste-ogeleri uç noktalarıyla konuşur
class ListeServisi {
  // Ayın listeleri öğeleriyle birlikte; İzlediklerim ve Okuduklarım her zaman gelir
  static Future<List<Liste>> ayinListeleri(String token, String ay) async {
    final liste = await ApiServisi.getListe('/listeler?ay=$ay', token: token);
    return liste.map((json) => Liste.fromJson(json as Map<String, dynamic>)).toList();
  }

  static Future<Liste> olustur(String token, {required String ay, required String ad, required String renk}) async {
    final json = await ApiServisi.post('/listeler', {'ay': ay, 'ad': ad, 'renk': renk}, token: token);
    return Liste.fromJson(json);
  }

  static Future<void> sil(String token, int listeId) {
    return ApiServisi.delete('/listeler/$listeId', token: token);
  }

  static Future<ListeOgesi> ogeEkle(String token, int listeId, String baslik) async {
    final json = await ApiServisi.post('/liste-ogeleri', {'liste_id': listeId, 'baslik': baslik}, token: token);
    return ListeOgesi.fromJson(json);
  }

  static Future<void> ogeSil(String token, int ogeId) {
    return ApiServisi.delete('/liste-ogeleri/$ogeId', token: token);
  }
}
