import 'package:flutter/material.dart';

import '../tema/renkler.dart';

// Düzenleme modunda kutunun dış çizgisini noktalı açık maviye çevirir.
// Çizgi kutunun üstüne çizilir; kutunun boyutu ve içindeki yazıların yeri değişmez.
class KesikliCerceve extends StatelessWidget {
  final bool acik;
  final double yaricap;
  final Widget child;

  const KesikliCerceve({super.key, required this.acik, required this.child, this.yaricap = 16});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: acik ? _KesikliCizgi(yaricap) : null,
      child: child,
    );
  }
}

class _KesikliCizgi extends CustomPainter {
  static const _kalinlik = 2.0;
  static const _cizgi = 6.0;
  static const _bosluk = 4.0;

  final double yaricap;

  const _KesikliCizgi(this.yaricap);

  @override
  void paint(Canvas canvas, Size size) {
    // Tasarımdaki gibi çizgi kutunun 1 px içinden geçer (outline-offset: -1px)
    final kutu = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(_kalinlik / 2),
      Radius.circular(yaricap - _kalinlik / 2),
    );
    final kalem = Paint()
      ..color = Renkler.duzenlemeCercevesi
      ..style = PaintingStyle.stroke
      ..strokeWidth = _kalinlik;

    for (final parca in (Path()..addRRect(kutu)).computeMetrics()) {
      var konum = 0.0;
      while (konum < parca.length) {
        canvas.drawPath(parca.extractPath(konum, konum + _cizgi), kalem);
        konum += _cizgi + _bosluk;
      }
    }
  }

  @override
  bool shouldRepaint(_KesikliCizgi eski) => eski.yaricap != yaricap;
}
