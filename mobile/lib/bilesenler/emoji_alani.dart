import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'aliskanlik_satiri.dart';

// Kesikli çerçeveli emoji alanı. Yalnızca bir emoji tutar: yeni emoji yazılınca eskisinin yerine geçer.
// Genel ekleme penceresindeki Alışkanlık formunda da kullanılır.
// Yazı alanı görünmezdir; emoji üstüne ayrıca çizilir. Böylece klavye alanı kaydırsa da
// (ör. SwiftKey emojiyi eklerken bir an iki emoji olur) emoji her zaman ortada görünür.
class EmojiAlani extends StatefulWidget {
  final TextEditingController denetleyici;
  final FocusNode? odak;
  final double boyut;
  final double yaziBoyutu;

  const EmojiAlani({super.key, required this.denetleyici, this.odak, required this.boyut, required this.yaziBoyutu});

  @override
  State<EmojiAlani> createState() => _EmojiAlaniState();
}

class _EmojiAlaniState extends State<EmojiAlani> {
  FocusNode? _kendiOdagi;
  FocusNode get _odak => widget.odak ?? (_kendiOdagi ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _odak.addListener(_odakDegisti);
  }

  @override
  void didUpdateWidget(EmojiAlani eski) {
    super.didUpdateWidget(eski);
    if (eski.odak != widget.odak) {
      (eski.odak ?? _kendiOdagi)?.removeListener(_odakDegisti);
      _odak.addListener(_odakDegisti);
    }
  }

  @override
  void dispose() {
    _odak.removeListener(_odakDegisti);
    _kendiOdagi?.dispose();
    super.dispose();
  }

  // Alana dokununca mevcut emoji seçilir: klavyeden seçilen emoji doğrudan onun yerine geçer
  void _odakDegisti() {
    if (!_odak.hasFocus) return;
    final d = widget.denetleyici;
    d.selection = TextSelection(baseOffset: 0, extentOffset: d.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final stil = TextStyle(fontSize: widget.yaziBoyutu, height: 1.15, shadows: AliskanlikEmojisi.golge);

    return Semantics(
      label: 'Emoji',
      child: CustomPaint(
        foregroundPainter: const KesikliKenar(),
        child: SizedBox.square(
          dimension: widget.boyut,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Center(
                  child: TextField(
                    controller: widget.denetleyici,
                    focusNode: _odak,
                    textAlign: TextAlign.center,
                    textInputAction: TextInputAction.done,
                    inputFormatters: const [TekEmojiBicimleyici()],
                    onSubmitted: (_) => _odak.unfocus(),
                    showCursor: false,
                    enableInteractiveSelection: false,
                    style: stil.copyWith(color: Colors.transparent, shadows: const []),
                    decoration: Tema.sadeAlan(),
                  ),
                ),
              ),
              IgnorePointer(
                child: ValueListenableBuilder(
                  valueListenable: widget.denetleyici,
                  builder: (_, deger, _) => Text(deger.text, maxLines: 1, style: stil),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Alanda yalnızca son yazılan karakter (emoji) kalır. Birden çok kod noktasından oluşan emojiler
// (ör. 👍🏽, 🇹🇷) tek karakter sayılır. Boşluklar yok sayılır: bazı klavyeler (ör. SwiftKey)
// emojinin önüne ve arkasına kendiliğinden boşluk ekler.
class TekEmojiBicimleyici extends TextInputFormatter {
  const TekEmojiBicimleyici();

  static Iterable<String> _dolu(String metin) => metin.characters.where((k) => k.trim().isNotEmpty);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue eski, TextEditingValue yeni) {
    // İmlecin solundaki son dolu karakter yeni yazılandır; yoksa metindeki son dolu karakter
    final imlec = yeni.selection.isValid ? yeni.selection.end.clamp(0, yeni.text.length) : yeni.text.length;
    final solundakiler = _dolu(yeni.text.substring(0, imlec));
    final hepsi = _dolu(yeni.text);
    final son = solundakiler.isNotEmpty ? solundakiler.last : (hepsi.isNotEmpty ? hepsi.last : '');
    if (son == yeni.text) return yeni;
    return TextEditingValue(
      text: son,
      selection: TextSelection.collapsed(offset: son.length),
    );
  }
}

// 1.5 px kesikli, 14 px köşeli çerçeve (#D8CCBA); emoji alanında ve boş durum kutusunda
class KesikliKenar extends CustomPainter {
  const KesikliKenar();

  @override
  void paint(Canvas canvas, Size size) {
    final kutu = RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(14));
    final kalem = Paint()
      ..color = Renkler.girisKenarlik
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final parca in (Path()..addRRect(kutu)).computeMetrics()) {
      for (var konum = 0.0; konum < parca.length; konum += 9) {
        canvas.drawPath(parca.extractPath(konum, konum + 5), kalem);
      }
    }
  }

  @override
  bool shouldRepaint(KesikliKenar eski) => false;
}
