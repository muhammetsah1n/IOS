import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/gun_karti.dart';
import '../servisler/gorev_deposu.dart';
import '../servisler/oturum.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../yardimcilar/tarih.dart';
import 'gunluk_sayfa.dart';

// Bugün sekmesi: selamlama ve gün kartları.
// Kartlar sağa-sola kaydırılarak (PageView) ya da oklarla önceki/sonraki güne geçilir.
class AnaSayfa extends StatefulWidget {
  // Profil fotoğrafına dokununca Profil sekmesine geçmek için
  final VoidCallback profilAc;

  const AnaSayfa({super.key, required this.profilAc});

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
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
    // Komşu günler önceden yüklenir; kaydırınca planlar ve yapılacaklar beklemeden görünür
    final gorevler = context.read<GorevDeposu>();
    for (final komsu in [Tarih.gunEkle(gun, -1), Tarih.gunEkle(gun, 1)]) {
      _depo.yukle(komsu);
      gorevler.yukle(komsu);
    }
  }

  void _kaydir(int yon) {
    _sayfalar.animateToPage(
      _sayfalar.page!.round() + yon,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  // Dört kareli buton: seçili gün tam ekran açılır (aylık görünüm 6. haftada bunun bir sonraki adımı olacak)
  Future<void> _gunlukSayfayiAc() async {
    final gorevler = context.read<GorevDeposu>();
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        // Yeni sayfa da aynı planları ve yapılacakları görsün diye depolar ona da verilir
        pageBuilder: (_, _, _) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: _depo),
            ChangeNotifierProvider.value(value: gorevler),
          ],
          child: const GunlukSayfa(),
        ),
        transitionsBuilder: (_, animasyon, _, sayfa) {
          final egri = CurvedAnimation(parent: animasyon, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: egri,
            child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(egri), child: sayfa),
          );
        },
      ),
    );
    // Günlük sayfada başka güne geçildiyse ana sayfa da o günden devam eder
    if (mounted) _sayfalar.jumpToPage(GunKarti.sayfaNo(_depo.bugun, _depo.seciliGun));
  }

  @override
  Widget build(BuildContext context) {
    final ad = context.watch<Oturum>().kullanici?.ad ?? '';

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _UstSatir(
              ad: ad,
              profilAc: widget.profilAc,
              gunlukSayfa: _gunlukSayfayiAc,
              onceki: () => _kaydir(-1),
              sonraki: () => _kaydir(1),
            ),
          ),
          const SizedBox(height: 16),
          // Kartlar arasında 16 px boşluk: PageView 12, her sayfa 8 px içeriden başlar (12 + 8 = 20)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: PageView.builder(
                controller: _sayfalar,
                onPageChanged: _sayfaDegisti,
                itemBuilder: (context, sayfa) => Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                  child: GunKarti(gun: GunKarti.sayfaninGunu(_depo.bugun, sayfa)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Profil fotoğrafı (şimdilik adın baş harfi), selamlama ve sağdaki üç buton
class _UstSatir extends StatelessWidget {
  final String ad;
  final VoidCallback profilAc;
  final VoidCallback gunlukSayfa;
  final VoidCallback onceki;
  final VoidCallback sonraki;

  const _UstSatir({
    required this.ad,
    required this.profilAc,
    required this.gunlukSayfa,
    required this.onceki,
    required this.sonraki,
  });

  @override
  Widget build(BuildContext context) {
    final basHarf = ad.isEmpty ? '?' : ad.characters.first.toUpperCase();

    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Profil ayarları',
          child: InkWell(
            onTap: profilAc,
            customBorder: const CircleBorder(),
            child: CircleAvatar(
              radius: 22,
              backgroundColor: Renkler.lacivert,
              child: Text(
                basHarf,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${Tarih.selamlama(DateTime.now())}, $ad',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Renkler.griMetin),
          ),
        ),
        const SizedBox(width: 8),
        YuvarlakButon(ikon: Icons.grid_view_rounded, aciklama: 'Günü tam ekran aç', onTap: gunlukSayfa),
        const SizedBox(width: 8),
        YuvarlakButon(ikon: Icons.chevron_left_rounded, aciklama: 'Önceki gün', onTap: onceki),
        const SizedBox(width: 8),
        YuvarlakButon(ikon: Icons.chevron_right_rounded, aciklama: 'Sonraki gün', onTap: sonraki),
      ],
    );
  }
}
