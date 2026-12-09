import '../servisler/api_servisi.dart';

// API'den gelen kullanıcı bilgisi
class Kullanici {
  final int id;
  final String ad;
  final String? kullaniciAdi;
  final String ePosta;
  final String rol;
  // API'deki adresleri (ör. /uploads/profil/3f2a....png); fotoğraf yüklenmediyse null
  final String? profilFoto;
  final String? kapakFoto;

  const Kullanici({
    required this.id,
    required this.ad,
    required this.kullaniciAdi,
    required this.ePosta,
    required this.rol,
    this.profilFoto,
    this.kapakFoto,
  });

  bool get yoneticiMi => rol == 'admin';

  // Uygulamada görünen ad: kullanıcı adı seçildiyse o, seçilmediyse kayıttaki ad
  String get gorunenAd => kullaniciAdi ?? ad;

  // Fotoğrafların tam adresi (Image.network için)
  String? get profilFotoAdresi => profilFoto == null ? null : '$apiAdresi$profilFoto';
  String? get kapakFotoAdresi => kapakFoto == null ? null : '$apiAdresi$kapakFoto';

  factory Kullanici.fromJson(Map<String, dynamic> json) {
    return Kullanici(
      id: json['id'] as int,
      ad: json['ad'] as String,
      kullaniciAdi: json['kullanici_adi'] as String?,
      ePosta: json['e_posta'] as String,
      rol: json['rol'] as String,
      profilFoto: json['profil_foto'] as String?,
      kapakFoto: json['kapak_foto'] as String?,
    );
  }
}
