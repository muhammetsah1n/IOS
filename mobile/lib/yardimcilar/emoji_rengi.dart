import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../tema/renkler.dart';

// Aylık takvimdeki hücreler alışkanlığın emojisinin baskın rengiyle boyanır (💧 mavi, 📖 kırmızı...).
// Emoji küçük bir resme çizilir, piksellerinin rengi tona göre gruplanır ve en ağır grubun ortalaması alınır.
class EmojiRengi {
  // Renk bulunamazsa (ör. siyah-beyaz bir emoji) lacivert kullanılır
  static const varsayilan = Renkler.lacivert;
  static const _boyut = 64;

  // Her emoji bir kez hesaplanır
  static final Map<String, Future<Color>> _hesaplananlar = {};

  static Future<Color> bul(String emoji) => _hesaplananlar.putIfAbsent(emoji, () => _hesapla(emoji));

  static Future<Color> _hesapla(String emoji) async {
    try {
      final kayit = ui.PictureRecorder();
      final yazi = TextPainter(
        text: TextSpan(text: emoji, style: const TextStyle(fontSize: 48)),
        textDirection: TextDirection.ltr,
      )..layout();
      yazi.paint(Canvas(kayit), Offset((_boyut - yazi.width) / 2, (_boyut - yazi.height) / 2));
      final resim = await kayit.endRecording().toImage(_boyut, _boyut);
      final veri = await resim.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      resim.dispose();
      if (veri == null) return varsayilan;
      return baskinRenk(veri.buffer.asUint8List()) ?? varsayilan;
    } catch (_) {
      return varsayilan;
    }
  }

  // RGBA piksellerden baskın rengi bulur; renkli piksel yoksa null döner.
  // Ton çemberi 24 parçaya bölünür; soluk (gri) ve koyu pikseller sayılmaz.
  static Color? baskinRenk(List<int> rgba) {
    final agirlik = List.filled(24, 0.0);
    final toplamR = List.filled(24, 0.0);
    final toplamG = List.filled(24, 0.0);
    final toplamB = List.filled(24, 0.0);

    for (var p = 0; p + 3 < rgba.length; p += 4) {
      if (rgba[p + 3] < 200) continue;
      final r = rgba[p], g = rgba[p + 1], b = rgba[p + 2];
      final enBuyuk = [r, g, b].reduce((x, y) => x > y ? x : y);
      final enKucuk = [r, g, b].reduce((x, y) => x < y ? x : y);
      final doygunluk = enBuyuk == 0 ? 0.0 : (enBuyuk - enKucuk) / enBuyuk;
      final parlaklik = enBuyuk / 255;
      if (doygunluk < 0.3 || parlaklik < 0.25) continue;

      final fark = (enBuyuk - enKucuk).toDouble();
      final double ton;
      if (enBuyuk == r) {
        ton = ((g - b) / fark + 6) % 6;
      } else if (enBuyuk == g) {
        ton = (b - r) / fark + 2;
      } else {
        ton = (r - g) / fark + 4;
      }
      final grup = (ton * 4).floor().clamp(0, 23);
      final w = doygunluk * parlaklik;
      agirlik[grup] += w;
      toplamR[grup] += r * w;
      toplamG[grup] += g * w;
      toplamB[grup] += b * w;
    }

    var enIyi = 0;
    for (var i = 1; i < 24; i++) {
      if (agirlik[i] > agirlik[enIyi]) enIyi = i;
    }
    final w = agirlik[enIyi];
    if (w == 0) return null;
    return Color.fromARGB(
      255,
      (toplamR[enIyi] / w).round(),
      (toplamG[enIyi] / w).round(),
      (toplamB[enIyi] / w).round(),
    );
  }

  // Rengi beyazla karıştırır: oran 1 ise rengin kendisi, 0 ise beyaz
  static Color acik(Color renk, double oran) => Color.lerp(const Color(0xFFFFFFFF), renk, oran)!;

  // Zemin açıksa koyu, koyuysa beyaz yazı
  static Color yaziRengi(Color zemin) {
    final parlaklik = (0.299 * zemin.r + 0.587 * zemin.g + 0.114 * zemin.b);
    return parlaklik > 0.62 ? Renkler.koyuMetin : const Color(0xFFFFFFFF);
  }
}
