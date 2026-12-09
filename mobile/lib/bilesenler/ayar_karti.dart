import 'package:flutter/material.dart';

import '../tema/renkler.dart';
import 'cizgi_ikon.dart';

// Profil sayfalarındaki beyaz, kenarlıklı kart; satırlar arasında ince çizgi
class AyarKarti extends StatelessWidget {
  final List<Widget> satirlar;

  const AyarKarti({super.key, required this.satirlar});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Renkler.kenarlik),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < satirlar.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: Renkler.kenarlik),
              satirlar[i],
            ],
          ],
        ),
      ),
    );
  }
}

// İkon + yazı (+ sağda değer) + ok. Çıkış satırında ok yoktur ve yazı kırmızıdır.
class AyarSatiri extends StatelessWidget {
  final String ikon;
  final String yazi;
  final String? deger;
  final VoidCallback onTap;
  final Color renk;
  final bool ok;

  const AyarSatiri({
    super.key,
    required this.ikon,
    required this.yazi,
    required this.onTap,
    this.deger,
    this.renk = Renkler.koyuMetin,
    this.ok = true,
  });

  @override
  Widget build(BuildContext context) {
    final yaziStili = TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: renk);

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              CizgiIkon(ikon, renk: renk, kalinlik: 1.7),
              const SizedBox(width: 14),
              if (deger == null)
                Expanded(child: Text(yazi, style: yaziStili))
              else ...[
                Text(yazi, style: yaziStili),
                const SizedBox(width: 14),
                // Uzun e-posta adresleri "..." ile kısaltılır
                Expanded(
                  child: Text(
                    deger!,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Renkler.griMetin),
                  ),
                ),
              ],
              if (ok) ...[
                const SizedBox(width: 14),
                const CizgiIkon(Ikonlar.ileri, boyut: 20, renk: Renkler.griMetin),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
