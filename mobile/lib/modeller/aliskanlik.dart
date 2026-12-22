// Her gün takip edilen alışkanlık (ör. 💧 Su içtim, hedef 8 bardak)
class Aliskanlik {
  final int id;
  final String emoji;
  final String ad;
  // Günlük hedef miktarı (en az 1)
  final int hedef;
  // İsteğe bağlı; yazılmadıysa boş metin
  final String birim;
  // Alışkanlığın eklendiği gün (aylık görünümde bundan önceki aylara gidilmez)
  final DateTime? olusturmaTarihi;

  const Aliskanlik({
    required this.id,
    required this.emoji,
    required this.ad,
    required this.hedef,
    this.birim = '',
    this.olusturmaTarihi,
  });

  factory Aliskanlik.fromJson(Map<String, dynamic> json) {
    return Aliskanlik(
      id: json['id'] as int,
      emoji: json['emoji'] as String,
      ad: json['ad'] as String,
      hedef: json['hedef'] as int,
      birim: json['birim'] as String? ?? '',
      olusturmaTarihi: json['olusturma_tarihi'] == null ? null : DateTime.parse(json['olusturma_tarihi'] as String),
    );
  }

  // API'ye gönderilen gövde (ekleme ve güncelleme)
  Map<String, dynamic> toJson() => {'emoji': emoji, 'ad': ad, 'hedef': hedef, 'birim': birim};

  Aliskanlik kopyala({String? emoji, String? ad, int? hedef, String? birim}) {
    return Aliskanlik(
      id: id,
      emoji: emoji ?? this.emoji,
      ad: ad ?? this.ad,
      hedef: hedef ?? this.hedef,
      birim: birim ?? this.birim,
      olusturmaTarihi: olusturmaTarihi,
    );
  }

  // Hedefin ne kadarı yapıldı (0..1); çubukların doluluğu için
  double oran(int miktar) => (miktar / hedef).clamp(0.0, 1.0);

  bool hedefTuttu(int miktar) => miktar >= hedef;
}

// Bir alışkanlığın bir aydaki günleri ve o ayın istatistikleri (GET /aliskanliklar/{id}/aylik)
class AylikGorunum {
  // Ayın her günü sırayla: (gün, miktar, istatistiğe girdi mi)
  final List<(DateTime, int, bool)> gunler;
  final int sayilanGun;
  final int hedefTuttu;
  final double gunlukOrtalama;
  final int enUzunSeri;

  const AylikGorunum({
    required this.gunler,
    required this.sayilanGun,
    required this.hedefTuttu,
    required this.gunlukOrtalama,
    required this.enUzunSeri,
  });

  factory AylikGorunum.fromJson(Map<String, dynamic> json) {
    final istatistik = json['istatistik'] as Map<String, dynamic>;
    return AylikGorunum(
      gunler: [
        for (final g in (json['gunler'] as List).cast<Map<String, dynamic>>())
          (DateTime.parse(g['tarih'] as String), g['miktar'] as int, g['sayildi'] as bool),
      ],
      sayilanGun: istatistik['sayilan_gun'] as int,
      hedefTuttu: istatistik['hedef_tuttu'] as int,
      gunlukOrtalama: (istatistik['gunluk_ortalama'] as num).toDouble(),
      enUzunSeri: istatistik['en_uzun_seri'] as int,
    );
  }
}
