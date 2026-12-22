import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/alt_menu.dart';
import '../bilesenler/desenli_arka_plan.dart';
import '../bilesenler/durum_mesajlari.dart';
import '../bilesenler/genel_ekleme.dart';
import '../servisler/aliskanlik_deposu.dart';
import '../servisler/api_servisi.dart';
import '../servisler/gorev_deposu.dart';
import '../servisler/liste_deposu.dart';
import '../servisler/not_deposu.dart';
import '../servisler/oturum.dart';
import '../servisler/plan_deposu.dart';
import 'aliskanliklar_sayfasi.dart';
import 'ana_sayfa.dart';
import 'ay_sayfasi.dart';
import 'profil_ekrani.dart';

// Giriş yapıldıktan sonra açılan ana yapı: üstte seçili sekmenin sayfası, altta alt menü
class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key});

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  // Geniş ekranlarda içeriğin en fazla genişliği
  static const genislikSiniri = 600.0;

  int _seciliSekme = 0;
  // + ile açılan Genel ekleme penceresi sayfaların yerine gösterilir
  bool _eklemeAcik = false;
  // Çıkış yapılınca bu ekranla birlikte kapanır; başka hesapla girilince planlar karışmaz
  late final PlanDeposu _planDeposu;
  late final GorevDeposu _gorevDeposu;
  late final NotDeposu _notDeposu;
  late final ListeDeposu _listeDeposu;
  late final AliskanlikDeposu _aliskanlikDeposu;
  // Ay sekmesi her açılışta Gün sekmesindeki günün ayından başlasın diye sayfa bununla yeniden kurulur
  int _ayAcilisi = 0;
  // Profil sekmesinde "Kullanıcı Bilgileri" görünümü açık mı (geri tuşu önce onu kapatır)
  bool _profilBilgileriAcik = false;

  @override
  void initState() {
    super.initState();
    final oturum = context.read<Oturum>();
    _planDeposu = PlanDeposu(token: oturum.token!, oturumDustu: oturum.cikisYap);
    _gorevDeposu = GorevDeposu(token: oturum.token!, oturumDustu: oturum.cikisYap);
    _notDeposu = NotDeposu(token: oturum.token!, oturumDustu: oturum.cikisYap);
    _listeDeposu = ListeDeposu(token: oturum.token!, oturumDustu: oturum.cikisYap);
    _aliskanlikDeposu = AliskanlikDeposu(token: oturum.token!, oturumDustu: oturum.cikisYap);
    ApiServisi.baglanti.addListener(_baglantiDegisti);
  }

  // Bağlantı geri gelince yüklenemeyen bölümler kendiliğinden yeniden istenir
  void _baglantiDegisti() {
    if (!ApiServisi.baglanti.value) return;
    _planDeposu.hatalilariYenile();
    _gorevDeposu.hatalilariYenile();
    _notDeposu.hatalilariYenile();
    _listeDeposu.hatalilariYenile();
    _aliskanlikDeposu.hatalilariYenile();
  }

  @override
  void dispose() {
    ApiServisi.baglanti.removeListener(_baglantiDegisti);
    _planDeposu.dispose();
    _gorevDeposu.dispose();
    _notDeposu.dispose();
    _listeDeposu.dispose();
    _aliskanlikDeposu.dispose();
    super.dispose();
  }

  // Plan, yapılacak, alışkanlık ya da not eklenince pencere kapanır ve Gün sekmesi eklendiği günden açılır
  void _eklendi(DateTime gun) {
    _planDeposu.gunuGoster(gun);
    setState(() {
      _eklemeAcik = false;
      _seciliSekme = 0;
    });
  }

  // Aylık takvimde bir güne dokununca Gün sekmesi o günden açılır
  void _gunAc(DateTime gun) {
    _planDeposu.gunuGoster(gun);
    setState(() => _seciliSekme = 0);
  }

  void _sekmeSecildi(int sira) {
    setState(() {
      if (sira == 1 && (_seciliSekme != 1 || _eklemeAcik)) _ayAcilisi++;
      // Profil sekmesine her gelişte Profil ayarları görünür
      if (sira != _seciliSekme) _profilBilgileriAcik = false;
      _seciliSekme = sira;
      _eklemeAcik = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold'un dışında okunduğu için klavyenin yüksekliğini içerir
    final klavyeAcik = MediaQuery.viewInsetsOf(context).bottom > 0;

    // Sırası alt menüdeki sekmelerle aynı: Gün, Ay, Alışkanlıklar, Profil
    final sayfalar = [
      AnaSayfa(profilAc: () => _sekmeSecildi(3)),
      AySayfasi(key: ValueKey('ay-$_ayAcilisi'), gunAc: _gunAc),
      const AliskanliklarSayfasi(),
      ProfilEkrani(
        bilgilerAcik: _profilBilgileriAcik,
        bilgilerAcikDegisti: (acik) => setState(() => _profilBilgileriAcik = acik),
        geriDon: () => _sekmeSecildi(0),
      ),
    ];

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _planDeposu),
        ChangeNotifierProvider.value(value: _gorevDeposu),
        ChangeNotifierProvider.value(value: _notDeposu),
        ChangeNotifierProvider.value(value: _listeDeposu),
        ChangeNotifierProvider.value(value: _aliskanlikDeposu),
      ],
      // Geri tuşu önce açık pencereyi (ya da Kullanıcı Bilgileri'ni) kapatır, sonra Gün sekmesine döner
      child: PopScope(
        canPop: _seciliSekme == 0 && !_eklemeAcik,
        onPopInvokedWithResult: (geriGidildi, _) {
          if (geriGidildi) return;
          if (_eklemeAcik) {
            setState(() => _eklemeAcik = false);
          } else if (_seciliSekme == 3 && _profilBilgileriAcik) {
            setState(() => _profilBilgileriAcik = false);
          } else {
            setState(() => _seciliSekme = 0);
          }
        },
        // Desen Scaffold'un dışında çizilir: klavye açılınca sayfa küçülse de desen kaymaz
        child: DesenliArkaPlan(
          desen: 'assets/images/arkaplan_uygulama.svg',
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              // Tablet gibi geniş ekranlarda sayfalar ortada, telefon genişliğine yakın kalır
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: genislikSiniri),
                  child: Column(
                    children: [
                      // Sunucuya ulaşılamayınca görünür
                      const BaglantiSeridi(),
                      Expanded(
                        // Pencere açılıp kapanırken hafifçe büyüyerek belirir (tasarımdaki gibi)
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          transitionBuilder: (cocuk, animasyon) => FadeTransition(
                            opacity: animasyon,
                            child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animasyon), child: cocuk),
                          ),
                          child: _eklemeAcik
                              ? Padding(
                                  key: const ValueKey('ekleme'),
                                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                                  child: GenelEkleme(baslangicGunu: _planDeposu.seciliGun, eklendi: _eklendi),
                                )
                              // IndexedStack, sekme değişince diğer sayfaların durumunu kaybetmez
                              : IndexedStack(key: const ValueKey('sayfalar'), index: _seciliSekme, children: sayfalar),
                        ),
                      ),
                      // Klavye açıkken alt menü gizlenir; klavyenin üstüne binip sayfayı itmez
                      if (!klavyeAcik)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: AltMenu(
                            seciliSekme: _seciliSekme,
                            sekmeSecildi: _sekmeSecildi,
                            artiBasildi: () => setState(() => _eklemeAcik = !_eklemeAcik),
                            eklemeAcik: _eklemeAcik,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
