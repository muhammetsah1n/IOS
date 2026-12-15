import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/gun_karti.dart';
import '../bilesenler/profil_fotografi.dart';
import '../modeller/kullanici.dart';
import '../servisler/aliskanlik_deposu.dart';
import '../servisler/gorev_deposu.dart';
import '../servisler/not_deposu.dart';
import '../servisler/oturum.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../yardimcilar/tarih.dart';

// Gün sekmesi: üstte profil fotoğrafı ve selamlama, altında gün kartları.
// Kartlar sağa-sola kaydırılarak (PageView) önceki/sonraki güne geçilir; sürüklerken kartlar hafifçe küçülür.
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
  late int _sonGunIstegi = _depo.gunIstegi;
  // Kartlar parmakla sürüklenirken true: kartlar %94'e küçülür (tasarımdaki ölçekli kayma)
  bool _surukleniyor = false;

  @override
  void initState() {
    super.initState();
    _depo.addListener(_gunIstegiGeldi);
  }

  @override
  void dispose() {
    _depo.removeListener(_gunIstegiGeldi);
    _sayfalar.dispose();
    super.dispose();
  }

  // Aylık takvimden ya da Genel eklemeden bir gün açılınca o günün sayfasına atlanır
  void _gunIstegiGeldi() {
    if (_depo.gunIstegi == _sonGunIstegi) return;
    _sonGunIstegi = _depo.gunIstegi;
    if (_sayfalar.hasClients) _sayfalar.jumpToPage(GunKarti.sayfaNo(_depo.bugun, _depo.seciliGun));
  }

  void _sayfaDegisti(int sayfa) {
    final gun = GunKarti.sayfaninGunu(_depo.bugun, sayfa);
    _depo.seciliGun = gun;
    // Komşu günler önceden yüklenir; kaydırınca planlar, yapılacaklar ve alışkanlıklar beklemeden görünür
    final gorevler = context.read<GorevDeposu>();
    final notlar = context.read<NotDeposu>();
    final aliskanliklar = context.read<AliskanlikDeposu>();
    for (final komsu in [Tarih.gunEkle(gun, -1), Tarih.gunEkle(gun, 1)]) {
      _depo.yukle(komsu);
      gorevler.yukle(komsu);
      notlar.yukle(komsu);
      aliskanliklar.gunleriYukle(komsu, komsu);
    }
  }

  // Yalnızca günler arası (yatay) kaydırma dinlenir; kartın içindeki dikey kaydırma değil
  bool _kaydirmaBildirimi(ScrollNotification bildirim) {
    if (bildirim.depth != 0) return false;
    if (bildirim is ScrollStartNotification && bildirim.dragDetails != null) {
      setState(() => _surukleniyor = true);
    } else if (bildirim is ScrollEndNotification && _surukleniyor) {
      setState(() => _surukleniyor = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final kullanici = context.watch<Oturum>().kullanici;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            // Çıkış yapılırken kullanıcı null olur; sayfa kapanana kadar üst satır boş kalır
            child: kullanici == null
                ? const SizedBox(height: 44)
                : _UstSatir(kullanici: kullanici, profilAc: widget.profilAc),
          ),
          const SizedBox(height: 16),
          // Kartlar arasında 16 px boşluk: PageView 12, her sayfa 8 px içeriden başlar (12 + 8 = 20)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AnimatedScale(
                scale: _surukleniyor ? 0.94 : 1,
                duration: const Duration(milliseconds: 240),
                curve: const Cubic(0.3, 0.7, 0.3, 1),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _kaydirmaBildirimi,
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
            ),
          ),
        ],
      ),
    );
  }
}

// Profil fotoğrafı (yüklenmediyse adın baş harfi) ve selamlama
class _UstSatir extends StatelessWidget {
  final Kullanici kullanici;
  final VoidCallback profilAc;

  const _UstSatir({required this.kullanici, required this.profilAc});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Profil ayarları',
            child: InkWell(
              onTap: profilAc,
              customBorder: const CircleBorder(),
              child: ProfilFotografi(kullanici: kullanici, cap: 44),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${Tarih.selamlama(DateTime.now())}, ${kullanici.gorunenAd}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Renkler.griMetin),
            ),
          ),
        ],
      ),
    );
  }
}
