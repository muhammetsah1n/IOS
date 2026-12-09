import 'package:flutter/material.dart';

import '../modeller/kullanici.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'cizgi_ikon.dart';
import 'profil_fotografi.dart';

// Profil ve Kullanıcı Bilgileri sayfalarının ortak üst kısmı:
// kapak fotoğrafı (390:188), üstüne taşan 132 px'lik yuvarlak profil fotoğrafı ve görünen ad.
class ProfilBasligi extends StatelessWidget {
  // Kapak fotoğrafının oranı; yükleme ekranında da bu oranla kırpılır
  static const kapakOrani = 390 / 188;
  static const _fotoCapi = 132.0;

  final Kullanici kullanici;
  final VoidCallback geri;
  final String geriEtiketi;
  final VoidCallback kapakDuzenle;
  final VoidCallback fotoDegistir;

  const ProfilBasligi({
    super.key,
    required this.kullanici,
    required this.geri,
    required this.geriEtiketi,
    required this.kapakDuzenle,
    required this.fotoDegistir,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, olcu) {
            final kapakYuksekligi = olcu.maxWidth / kapakOrani;
            // Fotoğraf kapağın altından yarısı kadar taşar; dokunulabilsin diye Stack o kadar uzatılır
            return SizedBox(
              height: kapakYuksekligi + _fotoCapi / 2,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: kapakYuksekligi,
                    child: _Kapak(adres: kullanici.kapakFotoAdresi),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    child: YuvarlakDugme(cizim: Ikonlar.geri, etiket: geriEtiketi, onTap: geri, kenarlik: false),
                  ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: YuvarlakDugme(
                      cizim: Ikonlar.kalem,
                      etiket: 'Kapak fotoğrafını düzenle',
                      onTap: kapakDuzenle,
                      ikonBoyutu: 18,
                      kenarlik: false,
                    ),
                  ),
                  Positioned(
                    top: kapakYuksekligi - _fotoCapi / 2,
                    left: (olcu.maxWidth - _fotoCapi) / 2,
                    child: _FotoVeKamera(kullanici: kullanici, fotoDegistir: fotoDegistir),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            kullanici.gorunenAd,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Tema.baslik(boyut: 24).copyWith(height: 1.15, letterSpacing: -0.48, color: Renkler.koyuMetin),
          ),
        ),
      ],
    );
  }
}

class _Kapak extends StatelessWidget {
  final String? adres;

  const _Kapak({required this.adres});

  @override
  Widget build(BuildContext context) {
    // Kapak yüklenmediyse tasarımdaki açık mavi-gri zemin görünür
    const zemin = ColoredBox(color: Color(0xFFDCE3F0));
    if (adres == null) return zemin;
    return Image.network(
      adres!,
      fit: BoxFit.cover,
      frameBuilder: (_, cocuk, kare, _) => kare == null ? zemin : cocuk,
      errorBuilder: (_, _, _) => zemin,
    );
  }
}

class _FotoVeKamera extends StatelessWidget {
  final Kullanici kullanici;
  final VoidCallback fotoDegistir;

  const _FotoVeKamera({required this.kullanici, required this.fotoDegistir});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: ProfilBasligi._fotoCapi,
      child: Stack(
        children: [
          // 4 px beyaz çerçeve
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: ProfilFotografi(kullanici: kullanici, cap: ProfilBasligi._fotoCapi - 8),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: Tooltip(
              message: 'Profil fotoğrafını değiştir',
              child: Material(
                color: Renkler.lacivert,
                shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 3)),
                child: InkWell(
                  onTap: fotoDegistir,
                  customBorder: const CircleBorder(),
                  child: const SizedBox.square(
                    dimension: 40,
                    child: Center(child: CizgiIkon(Ikonlar.kamera, boyut: 18, renk: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
