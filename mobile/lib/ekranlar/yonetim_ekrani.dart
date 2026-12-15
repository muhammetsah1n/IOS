import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/cizgi_ikon.dart';
import '../bilesenler/gun_plani.dart' show BilgiMesaji;
import '../bilesenler/onay_penceresi.dart';
import '../modeller/kullanici.dart';
import '../servisler/api_servisi.dart';
import '../servisler/oturum.dart';
import '../servisler/yonetim_servisi.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';

// Yönetim Paneli (yalnızca yönetici): kullanıcı listesi, arama, rol değiştirme ve hesap silme.
// Profil'deki "Yönetim Paneli" satırından açılır. Satır yalnızca yöneticiye görünür;
// API de her istekte rolü kontrol eder (yönetici olmayan 403 alır).
class YonetimEkrani extends StatefulWidget {
  const YonetimEkrani({super.key});

  @override
  State<YonetimEkrani> createState() => _YonetimEkraniState();
}

class _YonetimEkraniState extends State<YonetimEkrani> {
  final _arama = TextEditingController();
  List<Kullanici>? _kullanicilar;
  String? _hata;
  // İşlemi süren kullanıcıların butonları devre dışı kalır
  final Set<int> _islemde = {};

  late final Oturum _oturum = context.read<Oturum>();

  @override
  void initState() {
    super.initState();
    _arama.addListener(() => setState(() {}));
    _yukle();
  }

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    setState(() => _hata = null);
    try {
      final liste = await YonetimServisi.kullanicilar(_oturum.token!);
      if (mounted) setState(() => _kullanicilar = liste);
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      if (await _yetkiDustu(hata)) return;
      setState(() => _hata = hata.mesaj);
    }
  }

  // 401: oturum kapanır. 403: kullanıcı artık yönetici değil; bilgileri yenilenir ve ekran kapanır.
  Future<bool> _yetkiDustu(ApiHatasi hata) async {
    if (hata.durumKodu == 401) {
      await _oturum.cikisYap();
      return true;
    }
    if (hata.durumKodu == 403) {
      final mesajlar = ScaffoldMessenger.of(context);
      final gezgin = Navigator.of(context);
      await _oturum.bilgileriYenile();
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      if (mounted) gezgin.pop();
      return true;
    }
    return false;
  }

  void _bildir(String mesaj) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mesaj)));
  }

  Future<void> _rolDegistir(Kullanici k) async {
    final yeniRol = k.yoneticiMi ? 'kullanici' : 'admin';
    setState(() => _islemde.add(k.id));
    try {
      final guncel = await YonetimServisi.rolDegistir(_oturum.token!, k.id, yeniRol);
      if (!mounted) return;
      setState(() => _kullanicilar = [for (final x in _kullanicilar!) x.id == k.id ? guncel : x]);
      _bildir('${guncel.gorunenAd} artık ${guncel.yoneticiMi ? 'yönetici' : 'kullanıcı'}.');
    } on ApiHatasi catch (hata) {
      if (!mounted || await _yetkiDustu(hata)) return;
      _bildir(hata.mesaj);
      // Kullanıcı bu arada başka bir yönetici tarafından silinmiş olabilir
      if (hata.durumKodu == 404) _yukle();
    } finally {
      if (mounted) setState(() => _islemde.remove(k.id));
    }
  }

  Future<void> _sil(Kullanici k) async {
    final onay = await silmeOnayiIste(
      context,
      baslik: 'Kullanıcı silinsin mi?',
      vurgu: k.gorunenAd,
      aciklama: 'hesabı ve tüm verileri kalıcı olarak silinir. Bu işlem geri alınamaz.',
    );
    if (!onay || !mounted) return;
    setState(() => _islemde.add(k.id));
    try {
      await YonetimServisi.sil(_oturum.token!, k.id);
      if (!mounted) return;
      setState(
        () => _kullanicilar = [
          for (final x in _kullanicilar!)
            if (x.id != k.id) x,
        ],
      );
      _bildir('${k.gorunenAd} silindi.');
    } on ApiHatasi catch (hata) {
      if (!mounted || await _yetkiDustu(hata)) return;
      _bildir(hata.mesaj);
      if (hata.durumKodu == 404) _yukle();
    } finally {
      if (mounted) setState(() => _islemde.remove(k.id));
    }
  }

  // Türkçe büyük/küçük harf: "İ" → "i", "I" → "ı"
  static String _kucuk(String metin) => metin.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  List<Kullanici> _suzulmus(List<Kullanici> liste) {
    final aranan = _kucuk(_arama.text.trim());
    if (aranan.isEmpty) return liste;
    return [
      for (final k in liste)
        if ([k.ad, k.kullaniciAdi ?? '', k.ePosta].any((alan) => _kucuk(alan).contains(aranan))) k,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ben = context.watch<Oturum>().kullanici;
    final liste = _kullanicilar;

    return Scaffold(
      backgroundColor: Renkler.arkaPlan,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(
                children: [
                  YuvarlakDugme(cizim: Ikonlar.geri, etiket: 'Geri', onTap: () => Navigator.of(context).pop()),
                  Expanded(
                    child: Text(
                      'Yönetim',
                      textAlign: TextAlign.center,
                      style: Tema.baslik(boyut: 20)
                          .copyWith(height: 1.2, letterSpacing: -0.4, color: Renkler.koyuMetin),
                    ),
                  ),
                  // Başlık ortada kalsın diye geri butonu kadar boşluk
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: _AramaAlani(denetleyici: _arama),
            ),
            if (liste != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Sayac(sayi: liste.length, yazi: 'kullanıcı'),
                    _Sayac(sayi: liste.where((k) => k.yoneticiMi).length, yazi: 'yönetici'),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Expanded(child: _liste(ben)),
          ],
        ),
      ),
    );
  }

  Widget _liste(Kullanici? ben) {
    final liste = _kullanicilar;
    if (_hata != null) {
      return BilgiMesaji(
        ikon: Icons.cloud_off_rounded,
        mesaj: _hata!,
        buton: TextButton(onPressed: _yukle, child: const Text('Tekrar dene')),
      );
    }
    if (liste == null) return const Center(child: CircularProgressIndicator(color: Renkler.lacivert));

    final gorunen = _suzulmus(liste);
    return RefreshIndicator(
      color: Renkler.lacivert,
      onRefresh: _yukle,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        itemCount: gorunen.isEmpty ? 1 : gorunen.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (gorunen.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Text(
                'Kullanıcı bulunamadı.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Renkler.griMetin),
              ),
            );
          }
          final k = gorunen[i];
          return _KullaniciKarti(
            kullanici: k,
            benim: k.id == ben?.id,
            islemde: _islemde.contains(k.id),
            rolDegistir: () => _rolDegistir(k),
            sil: () => _sil(k),
          );
        },
      ),
    );
  }
}

class _AramaAlani extends StatelessWidget {
  final TextEditingController denetleyici;

  const _AramaAlani({required this.denetleyici});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        border: Border.all(color: Renkler.girisKenarlik, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CizgiIkon(Ikonlar.ara, boyut: 20, renk: Renkler.griMetin),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              label: 'Kullanıcı ara',
              child: TextField(
                controller: denetleyici,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 15, color: Renkler.koyuMetin),
                decoration: Tema.sadeAlan(
                  ipucu: 'Ad veya e-posta ara',
                  ipucuStili: TextStyle(fontSize: 15, color: Renkler.griMetin.withValues(alpha: 0.7)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Sayac extends StatelessWidget {
  final int sayi;
  final String yazi;

  const _Sayac({required this.sayi, required this.yazi});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$sayi',
            style: const TextStyle(fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
          ),
          TextSpan(text: ' $yazi'),
        ],
      ),
      style: const TextStyle(fontSize: 13, color: Renkler.griMetin),
    );
  }
}

// Kullanıcı kartı: avatar, ad, e-posta, rol rozeti; altında "Yönetici yap / Kullanıcı yap" ve sil.
// Kendi kartında butonlar yoktur (yönetici kendi rolünü düşüremez, kendini silemez).
class _KullaniciKarti extends StatelessWidget {
  final Kullanici kullanici;
  final bool benim;
  final bool islemde;
  final VoidCallback rolDegistir;
  final VoidCallback sil;

  const _KullaniciKarti({
    required this.kullanici,
    required this.benim,
    required this.islemde,
    required this.rolDegistir,
    required this.sil,
  });

  @override
  Widget build(BuildContext context) {
    final k = kullanici;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        border: Border.all(color: Renkler.kenarlik),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Avatar(kullanici: k),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      benim ? '${k.gorunenAd} (sen)' : k.gorunenAd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                    ),
                    Text(
                      k.ePosta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: Renkler.griMetin),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _RolRozeti(yonetici: k.yoneticiMi),
            ],
          ),
          if (!benim) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: islemde ? null : rolDegistir,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Renkler.lacivert,
                        side: const BorderSide(color: Renkler.lacivert, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      child: Text(k.yoneticiMi ? 'Kullanıcı yap' : 'Yönetici yap'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Kullanıcıyı sil',
                  child: Material(
                    color: Renkler.arkaPlan,
                    shape: const CircleBorder(side: BorderSide(color: Color(0xFFE9C4C0), width: 1.5)),
                    child: InkWell(
                      onTap: islemde ? null : sil,
                      customBorder: const CircleBorder(),
                      child: const SizedBox.square(
                        dimension: 44,
                        child: Center(child: CizgiIkon(Ikonlar.cop, boyut: 20, renk: Renkler.hata)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RolRozeti extends StatelessWidget {
  final bool yonetici;

  const _RolRozeti({required this.yonetici});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: yonetici ? Renkler.lacivert : Renkler.acikGriZemin,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        yonetici ? 'Yönetici' : 'Kullanıcı',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: yonetici ? Colors.white : Renkler.griMetin),
      ),
    );
  }
}

// Profil fotoğrafı varsa o, yoksa renkli daire içinde adın baş harfleri (en fazla iki)
class _Avatar extends StatelessWidget {
  final Kullanici kullanici;

  const _Avatar({required this.kullanici});

  static const _renkler = ['#1B2A4A', '#B8673A', '#3E8E6B', '#D9667F', '#4A7BD0', '#8B5CC9'];

  @override
  Widget build(BuildContext context) {
    final k = kullanici;
    final basHarfler = k.gorunenAd
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p.characters.first)
        .join()
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();
    final daire = Container(
      color: Renkler.koddan(_renkler[(k.id - 1) % _renkler.length]),
      alignment: Alignment.center,
      child: Text(
        basHarfler.isEmpty ? '?' : basHarfler,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
    final adres = k.profilFotoAdresi;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 44,
        child: ClipOval(
          child: adres == null
              ? daire
              : Image.network(
                  adres,
                  fit: BoxFit.cover,
                  frameBuilder: (_, cocuk, kare, _) => kare == null ? daire : cocuk,
                  errorBuilder: (_, _, _) => daire,
                ),
        ),
      ),
    );
  }
}
