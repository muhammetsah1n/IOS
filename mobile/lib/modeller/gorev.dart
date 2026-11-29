// Yapılacaklar listesindeki tek bir görev
class Gorev {
  final int id;
  final int grupId;
  final String metin;
  final bool tamamlandi;

  const Gorev({required this.id, required this.grupId, required this.metin, required this.tamamlandi});

  factory Gorev.fromJson(Map<String, dynamic> json) {
    return Gorev(
      id: json['id'] as int,
      grupId: json['grup_id'] as int,
      metin: json['metin'] as String,
      tamamlandi: json['tamamlandi'] as bool,
    );
  }

  // PUT isteğinde tüm alanlar gönderilir
  Map<String, dynamic> toJson() => {'metin': metin, 'tamamlandi': tamamlandi};

  Gorev copyWith({String? metin, bool? tamamlandi}) {
    return Gorev(id: id, grupId: grupId, metin: metin ?? this.metin, tamamlandi: tamamlandi ?? this.tamamlandi);
  }
}

// Bir günün görev grubu (ör. "Matematik").
// Adı boş (null) olan günlük grup, gruba bağlı olmayan görevleri tutar.
// Haftalık grup "Haftalık yapılacaklar"dır; tarihi haftanın pazartesisidir ve haftanın her gününde görünür.
class GorevGrubu {
  final int id;
  final DateTime tarih;
  final String? ad;
  final bool haftalik;
  final List<Gorev> gorevler;

  const GorevGrubu({
    required this.id,
    required this.tarih,
    required this.ad,
    required this.haftalik,
    required this.gorevler,
  });

  factory GorevGrubu.fromJson(Map<String, dynamic> json) {
    return GorevGrubu(
      id: json['id'] as int,
      tarih: DateTime.parse(json['tarih'] as String),
      ad: json['ad'] as String?,
      haftalik: json['tur'] == 'haftalik',
      gorevler: [for (final g in json['gorevler'] as List<dynamic>) Gorev.fromJson(g as Map<String, dynamic>)],
    );
  }

  // Gruba bağlı olmayan görevler: başlıksız ve kutusuz gösterilir
  bool get grupsuz => ad == null && !haftalik;

  int get tamamlananSayisi => gorevler.where((g) => g.tamamlandi).length;

  // İlerleme çubuğu için 0 ile 1 arası
  double get ilerleme => gorevler.isEmpty ? 0 : tamamlananSayisi / gorevler.length;

  GorevGrubu copyWith({String? ad, List<Gorev>? gorevler}) {
    return GorevGrubu(
      id: id,
      tarih: tarih,
      ad: ad ?? this.ad,
      haftalik: haftalik,
      gorevler: gorevler ?? this.gorevler,
    );
  }
}
