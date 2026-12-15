// Her gün takip edilen alışkanlık (ör. 💧 Su içtim, hedef 8 bardak)
class Aliskanlik {
  final int id;
  final String emoji;
  final String ad;
  // Günlük hedef miktarı (en az 1)
  final int hedef;
  // İsteğe bağlı; yazılmadıysa boş metin
  final String birim;

  const Aliskanlik({required this.id, required this.emoji, required this.ad, required this.hedef, this.birim = ''});

  factory Aliskanlik.fromJson(Map<String, dynamic> json) {
    return Aliskanlik(
      id: json['id'] as int,
      emoji: json['emoji'] as String,
      ad: json['ad'] as String,
      hedef: json['hedef'] as int,
      birim: json['birim'] as String? ?? '',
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
    );
  }

  // Hedefin ne kadarı yapıldı (0..1); çubukların doluluğu için
  double oran(int miktar) => (miktar / hedef).clamp(0.0, 1.0);

  bool hedefTuttu(int miktar) => miktar >= hedef;
}
