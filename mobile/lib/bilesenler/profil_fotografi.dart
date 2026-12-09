import 'package:flutter/material.dart';

import '../modeller/kullanici.dart';
import '../tema/renkler.dart';

// Yuvarlak profil fotoğrafı. Fotoğraf yüklenmediyse (ya da yüklenemezse) adın baş harfi gösterilir.
class ProfilFotografi extends StatelessWidget {
  final Kullanici kullanici;
  final double cap;

  const ProfilFotografi({super.key, required this.kullanici, required this.cap});

  @override
  Widget build(BuildContext context) {
    final ad = kullanici.gorunenAd;
    final basHarf = Container(
      color: Renkler.lacivert,
      alignment: Alignment.center,
      child: Text(
        ad.isEmpty ? '?' : ad.characters.first.toUpperCase(),
        style: TextStyle(fontSize: cap * 0.4, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
    final adres = kullanici.profilFotoAdresi;

    return SizedBox.square(
      dimension: cap,
      child: ClipOval(
        child: adres == null
            ? basHarf
            : Image.network(
                adres,
                fit: BoxFit.cover,
                // Yüklenirken ve bağlantı hatasında baş harf görünür
                frameBuilder: (_, cocuk, kare, _) => kare == null ? basHarf : cocuk,
                errorBuilder: (_, _, _) => basHarf,
              ),
      ),
    );
  }
}
