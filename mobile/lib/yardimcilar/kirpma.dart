import 'dart:math' as math;
import 'dart:ui';

// Fotoğraf kırpma ekranının hesapları (foto_yukleme_ekrani.dart).
// Fotoğraf, kırpma çerçevesinin ortasına yerleştirilir; 1× yakınlıkta çerçeveyi tam doldurur.
// kayma: fotoğrafın çerçeve ortasından ne kadar sürüklendiği (ekran pikseli).
class Kirpma {
  // Fotoğrafın ekrandaki ölçeği (fotoğraf pikseli başına ekran pikseli)
  static double olcek(Size foto, Size cerceve, double yakinlik) {
    final taban = math.max(cerceve.width / foto.width, cerceve.height / foto.height);
    return taban * yakinlik;
  }

  // Fotoğraf çerçevenin dışına kaydırılamaz; çerçevede boşluk kalmaz
  static Offset sinirla(Offset kayma, Size foto, Size cerceve, double yakinlik) {
    final s = olcek(foto, cerceve, yakinlik);
    final yatay = math.max(0.0, (foto.width * s - cerceve.width) / 2);
    final dikey = math.max(0.0, (foto.height * s - cerceve.height) / 2);
    return Offset(kayma.dx.clamp(-yatay, yatay), kayma.dy.clamp(-dikey, dikey));
  }

  // Çerçevenin içinde kalan bölge, fotoğrafın kendi pikselleri cinsinden
  static Rect kaynak(Size foto, Size cerceve, double yakinlik, Offset kayma) {
    final s = olcek(foto, cerceve, yakinlik);
    final sol = foto.width / 2 - (cerceve.width / 2 + kayma.dx) / s;
    final ust = foto.height / 2 - (cerceve.height / 2 + kayma.dy) / s;
    return Rect.fromLTWH(sol, ust, cerceve.width / s, cerceve.height / s);
  }
}
