import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tema/renkler.dart';

// Tasarımdaki çizgi ikonlar (24×24 görünüm alanında SVG çizimleri).
// Profil ve fotoğraf ekranlarında Material ikonları yerine bunlar kullanılır; tasarımla birebir aynıdır.
class Ikonlar {
  static const geri = '<path d="M14.5 6l-6 6 6 6"/>';
  static const ileri = '<path d="M9.5 6l6 6-6 6"/>';
  static const kalem = '<path d="M4 20h4L19.5 8.5a2.1 2.1 0 0 0-3-3L5 17z"/><path d="M14.5 7.5l3 3"/>';
  static const kamera =
      '<path d="M4 8.5A1.5 1.5 0 0 1 5.5 7h2L9 5h6l1.5 2h2A1.5 1.5 0 0 1 20 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-13'
      'A1.5 1.5 0 0 1 4 17.5z"/><circle cx="12" cy="13" r="3.2"/>';
  static const kisi = '<circle cx="12" cy="8.5" r="3.8"/><path d="M4.8 20c.9-3.5 3.8-5.3 7.2-5.3s6.3 1.8 7.2 5.3"/>';
  static const tema =
      '<path d="M12 3.5a8.5 8.5 0 1 0 0 17c1.4 0 2-.9 2-1.8 0-1.3-1.2-1.5-1.2-2.7 0-1 .8-1.7 1.9-1.7H17'
      'a3.5 3.5 0 0 0 3.5-3.5C20.5 6.7 16.8 3.5 12 3.5z"/><circle cx="7.8" cy="11" r="1"/>'
      '<circle cx="10.5" cy="7.6" r="1"/><circle cx="15" cy="7.8" r="1"/>';
  static const cikartma =
      '<path d="M5 4.5h14A1.5 1.5 0 0 1 20.5 6v8.5L14.5 20.5H5A1.5 1.5 0 0 1 3.5 19V6A1.5 1.5 0 0 1 5 4.5z"/>'
      '<path d="M20.5 14.5h-4.2a2 2 0 0 0-2 2v4"/><circle cx="9" cy="10" r=".8"/><circle cx="14.5" cy="10" r=".8"/>'
      '<path d="M8.5 13.5c1 1.2 2.1 1.7 3.2 1.7"/>';
  static const yillikTakvim =
      '<rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/><path d="M3.5 10h17M8 3v4M16 3v4"/>'
      '<path d="M8 14h2M11 14h2M14 14h2M8 17h2M11 17h2"/>';
  static const cikis = '<path d="M9.5 4.5H6.5A2 2 0 0 0 4.5 6.5v11a2 2 0 0 0 2 2h3"/><path d="M14 8l4 4-4 4M18 12H9.5"/>';
  static const ePosta = '<rect x="3.5" y="5.5" width="17" height="13" rx="3"/><path d="M4.5 8l7.5 5.5L19.5 8"/>';
  static const kilit = '<rect x="5" y="10.5" width="14" height="9.5" rx="2.5"/><path d="M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5"/>';
  static const fotograf =
      '<rect x="3.5" y="4.5" width="17" height="15" rx="2.5"/><circle cx="9" cy="10" r="1.6"/>'
      '<path d="M4 17l5-4.5 4 3.5 3-2.5 4 3.5"/>';
  static const yukle = '<path d="M12 16V5M7.5 9.5L12 5l4.5 4.5M5 19h14"/>';
  static const uzaklas = '<circle cx="12" cy="12" r="8"/><path d="M8.5 12h7"/>';
  static const yakinlas = '<circle cx="12" cy="12" r="8"/><path d="M8.5 12h7M12 8.5v7"/>';
  // Yönetim Paneli satırı (onay işaretli kalkan)
  static const kalkan =
      '<path d="M12 3.5l7 2.8v5.4c0 4.2-2.9 7.4-7 8.8-4.1-1.4-7-4.6-7-8.8V6.3z"/><path d="M9 12l2.2 2.2L15.2 10"/>';
  static const ara = '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4 4"/>';
  static const cop = '<path d="M4.5 7h15M9.5 7V5h5v2M6.5 7l.8 12h9.4l.8-12M10 11v5M14 11v5"/>';
}

class CizgiIkon extends StatelessWidget {
  final String cizim;
  final double boyut;
  final Color renk;
  final double kalinlik;

  const CizgiIkon(this.cizim, {super.key, this.boyut = 22, required this.renk, this.kalinlik = 1.8});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="$kalinlik" '
      'stroke-linecap="round" stroke-linejoin="round">$cizim</svg>',
      width: boyut,
      height: boyut,
      colorFilter: ColorFilter.mode(renk, BlendMode.srcIn),
    );
  }
}

// 44 px'lik yuvarlak ikon butonu (geri, kapak fotoğrafını düzenle ...)
class YuvarlakDugme extends StatelessWidget {
  final String cizim;
  final String etiket;
  final VoidCallback onTap;
  final double ikonBoyutu;
  // Beyaz zemin üzerindeki sayfalarda kenarlık çizilir; kapak fotoğrafının üstünde çizilmez
  final bool kenarlik;

  const YuvarlakDugme({
    super.key,
    required this.cizim,
    required this.etiket,
    required this.onTap,
    this.ikonBoyutu = 22,
    this.kenarlik = true,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: etiket,
      child: Material(
        color: Colors.white,
        shape: CircleBorder(
          side: kenarlik ? const BorderSide(color: Renkler.kenarlik) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: CizgiIkon(cizim, boyut: ikonBoyutu, renk: Renkler.koyuMetin)),
          ),
        ),
      ),
    );
  }
}
