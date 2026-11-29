import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/gun_karti.dart';
import '../servisler/gorev_deposu.dart';
import '../servisler/plan_deposu.dart';
import '../yardimcilar/tarih.dart';

// Günlük sayfa: ana sayfadaki gün kartının tam ekran hali (alt menü yok).
// Burada da günler arasında kaydırılabilir; sağ üstteki buton ana sayfaya döner.
class GunlukSayfa extends StatefulWidget {
  const GunlukSayfa({super.key});

  @override
  State<GunlukSayfa> createState() => _GunlukSayfaState();
}

class _GunlukSayfaState extends State<GunlukSayfa> {
  late final PlanDeposu _depo = context.read<PlanDeposu>();
  late final PageController _sayfalar = PageController(
    initialPage: GunKarti.sayfaNo(_depo.bugun, _depo.seciliGun),
  );

  @override
  void dispose() {
    _sayfalar.dispose();
    super.dispose();
  }

  void _sayfaDegisti(int sayfa) {
    final gun = GunKarti.sayfaninGunu(_depo.bugun, sayfa);
    _depo.seciliGun = gun;
    final gorevler = context.read<GorevDeposu>();
    for (final komsu in [Tarih.gunEkle(gun, -1), Tarih.gunEkle(gun, 1)]) {
      _depo.yukle(komsu);
      gorevler.yukle(komsu);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _sayfalar,
              onPageChanged: _sayfaDegisti,
              itemBuilder: (context, sayfa) =>
                  GunKarti(gun: GunKarti.sayfaninGunu(_depo.bugun, sayfa), tamEkran: true),
            ),
            // Tasarımda bu buton aylık görünüme geçiyor; aylık görünüm 6. haftada eklenince oraya bağlanacak
            Positioned(
              top: 18,
              right: 20,
              child: YuvarlakButon(
                ikon: Icons.grid_view_rounded,
                aciklama: 'Ana sayfaya dön',
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
