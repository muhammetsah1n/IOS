import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../modeller/aliskanlik.dart';
import '../servisler/api_servisi.dart';
import '../tema/renkler.dart';

// Alışkanlık satırı: emoji, ad ve ilerleme çubuğu; sağda günün miktarı (+ / −) ve "/ hedef birim".
// Gün kartındaki "Alışkanlıklar" bölümünde ve Alışkanlıklar sekmesindeki kartlarda kullanılır.
class AliskanlikSatiri extends StatelessWidget {
  final Aliskanlik aliskanlik;
  final int miktar;
  // Yeni miktarla çağrılır; API hatası olursa ApiHatasi fırlatır
  final Future<void> Function(int) miktarDegisti;

  const AliskanlikSatiri({super.key, required this.aliskanlik, required this.miktar, required this.miktarDegisti});

  @override
  Widget build(BuildContext context) {
    final a = aliskanlik;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          AliskanlikEmojisi(emoji: a.emoji),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  a.ad,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Renkler.koyuMetin,
                  ),
                ),
                const SizedBox(height: 8),
                IlerlemeCubugu(oran: a.oran(miktar), tamam: a.hedefTuttu(miktar), yukseklik: 5),
              ],
            ),
          ),
          const SizedBox(width: 12),
          MiktarKutusu(ad: a.ad, miktar: miktar, degisti: miktarDegisti),
          const SizedBox(width: 6),
          // Uzun birimler satırı taşırmasın diye sınırlıdır
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 80),
            child: Text(
              '/ ${a.hedef}${a.birim.isEmpty ? '' : ' ${a.birim}'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Renkler.griMetin),
            ),
          ),
        ],
      ),
    );
  }
}

// Alışkanlık kartlarının beyaz, kenarlıklı, gölgeli kutusu (18 px köşe, 8 px iç boşluk)
class AliskanlikKutusu extends StatelessWidget {
  final Widget child;

  const AliskanlikKutusu({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Renkler.kenarlik),
        boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: child,
    );
  }
}

// Gölgeli büyük emoji (48 px'lik alanın ortasında)
class AliskanlikEmojisi extends StatelessWidget {
  final String emoji;
  final double boyut;

  const AliskanlikEmojisi({super.key, required this.emoji, this.boyut = 40});

  static const golge = [Shadow(color: Color(0x470E1424), blurRadius: 4, offset: Offset(0, 3))];

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: boyut + 8,
      child: Center(
        child: Text(
          emoji,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: boyut, height: 1, shadows: golge),
        ),
      ),
    );
  }
}

// İnce ilerleme çubuğu; hedef tutunca bakır, tutmadıkça lacivert
class IlerlemeCubugu extends StatelessWidget {
  final double oran;
  final bool tamam;
  final double yukseklik;

  const IlerlemeCubugu({super.key, required this.oran, required this.tamam, this.yukseklik = 5});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(yukseklik),
      child: Container(
        height: yukseklik,
        color: Renkler.ilerlemeZemini,
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: const Duration(milliseconds: 240),
          widthFactor: oran,
          child: Container(
            decoration: BoxDecoration(
              color: tamam ? Renkler.bakir : Renkler.lacivert,
              borderRadius: BorderRadius.circular(yukseklik),
            ),
          ),
        ),
      ),
    );
  }
}

// Günün miktarı: ortada yazılabilen sayı, sağında üst üste küçük + ve − butonları (72×44).
// Sayı yazılınca klavyeden çıkınca ya da "Bitti"ye basınca kaydedilir.
class MiktarKutusu extends StatefulWidget {
  final String ad;
  final int miktar;
  final Future<void> Function(int) degisti;

  const MiktarKutusu({super.key, required this.ad, required this.miktar, required this.degisti});

  // Miktar en fazla 5 haneli olabilir (API de 100000'e kadar kabul eder)
  static const enFazla = 99999;

  @override
  State<MiktarKutusu> createState() => _MiktarKutusuState();
}

class _MiktarKutusuState extends State<MiktarKutusu> {
  late final TextEditingController _denetleyici = TextEditingController(text: '${widget.miktar}');
  final FocusNode _odak = FocusNode();

  @override
  void initState() {
    super.initState();
    _odak.addListener(() {
      if (!_odak.hasFocus) _yaziyiKaydet();
    });
  }

  @override
  void didUpdateWidget(MiktarKutusu eski) {
    super.didUpdateWidget(eski);
    // Miktar başka yerden değişince (+ / −, öbür sayfa ya da hata sonrası geri alma) alan güncellenir
    if (!_odak.hasFocus && _denetleyici.text != '${widget.miktar}') _denetleyici.text = '${widget.miktar}';
  }

  @override
  void dispose() {
    _denetleyici.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _yaziyiKaydet() {
    final yeni = int.tryParse(_denetleyici.text.trim());
    if (yeni == null) {
      // Boş bırakılırsa eski miktar geri yazılır
      _denetleyici.text = '${widget.miktar}';
      return;
    }
    if (yeni != widget.miktar) _gonder(yeni);
  }

  Future<void> _gonder(int yeni) async {
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await widget.degisti(yeni.clamp(0, MiktarKutusu.enFazla));
    } on ApiHatasi catch (hata) {
      mesajlar
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Miktar kaydedilemedi. ${hata.mesaj}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 44,
      child: Stack(
        children: [
          Positioned.fill(
            right: 28,
            child: Semantics(
              label: '${widget.ad} bugünkü miktar',
              child: TextField(
                controller: _denetleyici,
                focusNode: _odak,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                onSubmitted: (_) => _odak.unfocus(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            bottom: 4,
            width: 24,
            child: Column(
              children: [
                _KucukButon(ikon: Icons.add_rounded, aciklama: 'Artır', onTap: () => _gonder(widget.miktar + 1)),
                const SizedBox(height: 2),
                _KucukButon(
                  ikon: Icons.remove_rounded,
                  aciklama: 'Azalt',
                  onTap: widget.miktar > 0 ? () => _gonder(widget.miktar - 1) : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KucukButon extends StatelessWidget {
  final IconData ikon;
  final String aciklama;
  final VoidCallback? onTap;

  const _KucukButon({required this.ikon, required this.aciklama, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: aciklama,
        child: Material(
          color: Renkler.acikGriZemin,
          borderRadius: BorderRadius.circular(7),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(7),
            child: SizedBox(
              width: double.infinity,
              child: Icon(ikon, size: 14, color: onTap == null ? Renkler.pasifButon : Renkler.lacivert),
            ),
          ),
        ),
      ),
    );
  }
}
