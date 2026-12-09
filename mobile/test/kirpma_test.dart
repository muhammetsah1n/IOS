import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:quick_tick/yardimcilar/kirpma.dart';

void main() {
  // 2000×1000'lik yatay fotoğraf, 240×240'lık profil çerçevesi
  const foto = Size(2000, 1000);
  const cerceve = Size(240, 240);

  test('1× yakınlıkta fotoğraf çerçeveyi tam doldurur ve ortadan kesilir', () {
    // Kısa kenar (1000 px) çerçeveye (240 px) sığdırılır
    expect(Kirpma.olcek(foto, cerceve, 1), closeTo(0.24, 1e-9));
    final r = Kirpma.kaynak(foto, cerceve, 1, Offset.zero);
    expect(r.left, closeTo(500, 1e-6));
    expect(r.top, closeTo(0, 1e-6));
    expect(r.width, closeTo(1000, 1e-6));
    expect(r.height, closeTo(1000, 1e-6));
  });

  test('2× yakınlıkta ortadaki yarım alan kesilir', () {
    final r = Kirpma.kaynak(foto, cerceve, 2, Offset.zero);
    expect(r, _yakin(const Rect.fromLTWH(750, 250, 500, 500)));
  });

  test('fotoğraf sağa sürüklenince sol taraf görünür; sınırın ötesine gidilemez', () {
    // 1×'te yatayda (2000*0.24 - 240) / 2 = 120 px kaydırılabilir, dikeyde hiç
    final kayma = Kirpma.sinirla(const Offset(500, 50), foto, cerceve, 1);
    expect(kayma, const Offset(120, 0));
    final r = Kirpma.kaynak(foto, cerceve, 1, kayma);
    expect(r.left, closeTo(0, 1e-6));
  });

  test('kapak oranında (390:188) çıktı oranı korunur', () {
    const kapak = Size(350, 350 * 188 / 390);
    final r = Kirpma.kaynak(const Size(1200, 1600), kapak, 1.5, const Offset(10, -20));
    expect(r.width / r.height, closeTo(390 / 188, 1e-9));
    // Kaynak bölge fotoğrafın dışına taşmaz
    final k = Kirpma.sinirla(const Offset(9999, 9999), const Size(1200, 1600), kapak, 1.5);
    final r2 = Kirpma.kaynak(const Size(1200, 1600), kapak, 1.5, k);
    expect(r2.left, greaterThanOrEqualTo(-1e-6));
    expect(r2.top, greaterThanOrEqualTo(-1e-6));
  });
}

Matcher _yakin(Rect beklenen) => predicate<Rect>(
      (r) =>
          (r.left - beklenen.left).abs() < 1e-6 &&
          (r.top - beklenen.top).abs() < 1e-6 &&
          (r.width - beklenen.width).abs() < 1e-6 &&
          (r.height - beklenen.height).abs() < 1e-6,
      '$beklenen',
    );
