import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../bilesenler/aliskanlik_ayrintisi.dart';
import '../bilesenler/aliskanlik_satiri.dart';
import '../bilesenler/cizgi_ikon.dart';
import '../bilesenler/emoji_alani.dart';
import '../bilesenler/durum_mesajlari.dart';
import '../bilesenler/onay_penceresi.dart';
import '../modeller/aliskanlik.dart';
import '../servisler/aliskanlik_deposu.dart';
import '../servisler/api_servisi.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';

// Alışkanlıklar sekmesi: her alışkanlık bir kart; bugünün miktarı (+ / −) ve bu haftanın görünümü.
// Kartın altındaki ok, kartı açar: o alışkanlığın aylık takvimi ve istatistikleri (diğer kartlar gizlenir).
// Kalem butonuyla düzenleme moduna geçilir: emoji, ad, hedef ve birim değiştirilir, alışkanlık silinir,
// "Alışkanlık ekle" ile yenisi eklenir.
class AliskanliklarSayfasi extends StatefulWidget {
  const AliskanliklarSayfasi({super.key});

  @override
  State<AliskanliklarSayfasi> createState() => _AliskanliklarSayfasiState();
}

class _AliskanliklarSayfasiState extends State<AliskanliklarSayfasi> {
  bool _duzenleniyor = false;
  bool _ekleniyor = false;
  // Ayrıntısı açık alışkanlık ve gösterilen ay
  int? _acikId;
  DateTime _acikAy = DateTime.now();

  AliskanlikDeposu get _depo => context.read<AliskanlikDeposu>();
  DateTime get _pazartesi => Tarih.haftaBasi(_depo.bugun);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _yukle();
    });
  }

  Future<void> _yukle({bool yenile = false}) {
    final acik = _acikId;
    return Future.wait([
      _depo.yukle(yenile: yenile),
      _depo.gunleriYukle(_pazartesi, Tarih.gunEkle(_pazartesi, 6), yenile: yenile),
      if (acik != null) _depo.aylikYukle(acik, Tarih.ayAnahtari(_acikAy), yenile: yenile),
    ]);
  }

  void _duzenlemeyiDegistir() {
    // Açık yazı alanı kapanır; alanlar kapanırken değişiklikler kaydedilir
    FocusScope.of(context).unfocus();
    setState(() {
      _duzenleniyor = !_duzenleniyor;
      _acikId = null;
    });
  }

  // Kart açılınca bu ayın takvimi ve istatistikleri istenir; açık kart tekrar basılınca kapanır
  void _ayrintiyiDegistir(Aliskanlik a) {
    if (_acikId == a.id) {
      setState(() => _acikId = null);
      return;
    }
    final bugun = _depo.bugun;
    setState(() {
      _acikId = a.id;
      _acikAy = DateTime(bugun.year, bugun.month);
    });
    _depo.aylikYukle(a.id, Tarih.ayAnahtari(_acikAy));
  }

  void _ayDegisti(DateTime ay) {
    setState(() => _acikAy = ay);
    final acik = _acikId;
    if (acik != null) _depo.aylikYukle(acik, Tarih.ayAnahtari(ay));
  }

  // Tasarımdaki gibi hazır bir kart eklenir; adı ve hedefi kartın üstünde değiştirilir
  Future<void> _yeniAliskanlik() async {
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _ekleniyor = true);
    try {
      await _depo.aliskanlikEkle(const Aliskanlik(id: 0, emoji: '⭐', ad: 'Yeni alışkanlık', hedef: 10));
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _ekleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<AliskanlikDeposu>();
    final aliskanliklar = depo.aliskanliklar;
    final bugun = depo.bugun;

    final List<Widget> icerik;
    if (depo.listeHatasi != null) {
      icerik = [
        HataMesaji(mesaj: depo.listeHatasi!, tekrarDene: () => _yukle(yenile: true)),
      ];
    } else if (aliskanliklar == null) {
      icerik = const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
        ),
      ];
    } else {
      // Bir kartın ayrıntısı açıksa yalnızca o kart görünür
      final acik = aliskanliklar.where((a) => a.id == _acikId).firstOrNull;
      final gorunenler = acik == null || _duzenleniyor ? aliskanliklar : [acik];
      icerik = [
        for (final a in gorunenler)
          _duzenleniyor
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AliskanlikKutusu(
                    child: _AliskanlikDuzenleyici(key: ValueKey('duzenle-${a.id}'), aliskanlik: a),
                  ),
                )
              : _AcilirKart(
                  key: ValueKey('kart-${a.id}'),
                  aliskanlik: a,
                  acik: a == acik,
                  degistir: () => _ayrintiyiDegistir(a),
                  child: a == acik
                      ? AliskanlikAyrintisi(aliskanlik: a, ay: _acikAy, ayDegisti: _ayDegisti)
                      : _AliskanlikKarti(aliskanlik: a, pazartesi: _pazartesi),
                ),
        if (aliskanliklar.isEmpty && !_duzenleniyor) const _BosDurum(),
        if (_duzenleniyor) _EkleButonu(yukleniyor: _ekleniyor, onTap: _yeniAliskanlik),
      ];
    }

    return RefreshIndicator(
      color: Renkler.lacivert,
      onRefresh: () => _yukle(yenile: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          _Baslik(
            tarih: 'Bugün · ${bugun.day} ${Tarih.ayAdi(bugun)} ${bugun.year}',
            duzenleniyor: _duzenleniyor,
            degistir: _duzenlemeyiDegistir,
          ),
          const SizedBox(height: 16),
          ...icerik,
        ],
      ),
    );
  }
}

// Sayfanın üstü: tarih, "Alışkanlıklar" başlığı ve kalem / "Bitti" butonu
class _Baslik extends StatelessWidget {
  final String tarih;
  final bool duzenleniyor;
  final VoidCallback degistir;

  const _Baslik({required this.tarih, required this.duzenleniyor, required this.degistir});

  @override
  Widget build(BuildContext context) {
    // Yükseklik sabit değil: büyük yazı boyutunda başlık iki satıra inebilir
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tarih,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Renkler.griMetin),
                ),
                const SizedBox(height: 2),
                Text(
                  'Alışkanlıklar',
                  style: Tema.baslik(boyut: 32).copyWith(height: 1.1, letterSpacing: -0.64, color: Renkler.koyuMetin),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (duzenleniyor)
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: degistir,
                style: FilledButton.styleFrom(
                  backgroundColor: Renkler.lacivert,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                child: const Text('Bitti'),
              ),
            )
          else
            YuvarlakDugme(cizim: Ikonlar.kalem, etiket: 'Alışkanlıkları düzenle', ikonBoyutu: 18, onTap: degistir),
        ],
      ),
    );
  }
}

// Görünüm modundaki kart ve altındaki aç/kapat oku. Ok kartın alt kenarına oturur;
// dokunma alanı 44 px olsun diye kartın altında 22 px boşluk bırakılır.
class _AcilirKart extends StatelessWidget {
  final Aliskanlik aliskanlik;
  final bool acik;
  final VoidCallback degistir;
  final Widget child;

  const _AcilirKart({
    super.key,
    required this.aliskanlik,
    required this.acik,
    required this.degistir,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: AliskanlikKutusu(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: Semantics(
                container: true,
                button: true,
                expanded: acik,
                label: '${aliskanlik.ad} ayrıntısını aç/kapat',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: degistir,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Renkler.arkaPlan,
                          shape: BoxShape.circle,
                          border: Border.all(color: Renkler.kenarlik),
                          boxShadow: const [BoxShadow(color: Color(0x1A0E1424), blurRadius: 10, offset: Offset(0, 4))],
                        ),
                        child: AnimatedRotation(
                          turns: acik ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: Renkler.lacivert),
                        ),
                      ),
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

// Görünüm modundaki kart: alışkanlık satırı ve altında haftalık görünüm
class _AliskanlikKarti extends StatelessWidget {
  final Aliskanlik aliskanlik;
  final DateTime pazartesi;

  const _AliskanlikKarti({required this.aliskanlik, required this.pazartesi});

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<AliskanlikDeposu>();
    final bugun = depo.bugun;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AliskanlikSatiri(
          aliskanlik: aliskanlik,
          miktar: depo.miktar(aliskanlik.id, bugun),
          miktarDegisti: (miktar) => depo.miktarAyarla(aliskanlik.id, bugun, miktar),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Renkler.kenarlik)),
          ),
          child: Semantics(
            container: true,
            label: '${aliskanlik.ad} haftalık görünüm',
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _HaftaGunu(
                      aliskanlik: aliskanlik,
                      gun: Tarih.gunEkle(pazartesi, i),
                      bugun: bugun,
                      miktar: depo.miktar(aliskanlik.id, Tarih.gunEkle(pazartesi, i)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// Haftalık görünümde bir gün: alttan dolan çubuk, günün baş harfi ve miktar (gelecek günlerde "–")
class _HaftaGunu extends StatelessWidget {
  final Aliskanlik aliskanlik;
  final DateTime gun;
  final DateTime bugun;
  final int miktar;

  const _HaftaGunu({required this.aliskanlik, required this.gun, required this.bugun, required this.miktar});

  @override
  Widget build(BuildContext context) {
    final fark = Tarih.gunFarki(gun, bugun);
    final gelecek = fark > 0;
    final bugunMu = fark == 0;
    final oran = gelecek ? 0.0 : aliskanlik.oran(miktar);

    return Column(
      children: [
        Container(
          width: 18,
          height: 36,
          decoration: BoxDecoration(color: Renkler.ilerlemeZemini, borderRadius: BorderRadius.circular(6)),
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.antiAlias,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: 36 * oran,
            decoration: BoxDecoration(
              color: aliskanlik.hedefTuttu(miktar) ? Renkler.bakir : Renkler.lacivert,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Tarih.kisaGunAdi(gun).characters.first,
          style: TextStyle(
            fontSize: 11,
            height: 1,
            fontWeight: bugunMu ? FontWeight.w800 : FontWeight.w500,
            color: bugunMu ? Renkler.lacivert : Renkler.griMetin,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          gelecek ? '–' : '$miktar',
          maxLines: 1,
          style: const TextStyle(fontSize: 10, height: 1, color: Renkler.griMetin),
        ),
      ],
    );
  }
}

// Düzenleme modundaki kart: emoji, ad, sil; altında hedef ve birim.
// Alandan çıkınca, klavyede "Bitti"ye basınca ya da düzenleme bitince kaydedilir.
class _AliskanlikDuzenleyici extends StatefulWidget {
  final Aliskanlik aliskanlik;

  const _AliskanlikDuzenleyici({super.key, required this.aliskanlik});

  @override
  State<_AliskanlikDuzenleyici> createState() => _AliskanlikDuzenleyiciState();
}

class _AliskanlikDuzenleyiciState extends State<_AliskanlikDuzenleyici> {
  late final _emoji = TextEditingController(text: widget.aliskanlik.emoji);
  late final _ad = TextEditingController(text: widget.aliskanlik.ad);
  late final _hedef = TextEditingController(text: '${widget.aliskanlik.hedef}');
  late final _birim = TextEditingController(text: widget.aliskanlik.birim);
  final _odaklar = List.generate(4, (_) => FocusNode());

  // Kapanırken context kullanılamadığı için baştan alınır
  late AliskanlikDeposu _depo;
  late ScaffoldMessengerState _mesajlar;
  Aliskanlik? _sonGonderilen;

  @override
  void initState() {
    super.initState();
    for (final odak in _odaklar) {
      odak.addListener(() {
        if (!odak.hasFocus) _kaydet();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _depo = context.read<AliskanlikDeposu>();
    _mesajlar = ScaffoldMessenger.of(context);
  }

  @override
  void didUpdateWidget(_AliskanlikDuzenleyici eski) {
    super.didUpdateWidget(eski);
    // Kayıt hata verip eski haline dönünce alanlar da güncellenir
    if (widget.aliskanlik != eski.aliskanlik && !_odaklar.any((o) => o.hasFocus)) _doldur(widget.aliskanlik);
  }

  @override
  void dispose() {
    // "Bitti"ye basılınca kart kapanır; yazılan ama kaydedilmeyen değişiklik gönderilir
    final yeni = _yeniHali(uyar: false);
    if (yeni != null && _degisti(yeni)) {
      final depo = _depo;
      final mesajlar = _mesajlar;
      WidgetsBinding.instance.addPostFrameCallback((_) => _gonder(depo, mesajlar, yeni));
    }
    for (final d in [_emoji, _ad, _hedef, _birim]) {
      d.dispose();
    }
    for (final o in _odaklar) {
      o.dispose();
    }
    super.dispose();
  }

  void _doldur(Aliskanlik a) {
    _emoji.text = a.emoji;
    _ad.text = a.ad;
    _hedef.text = '${a.hedef}';
    _birim.text = a.birim;
  }

  bool _degisti(Aliskanlik yeni) {
    final a = widget.aliskanlik;
    if (_sonGonderilen != null && _ayni(yeni, _sonGonderilen!)) return false;
    return !_ayni(yeni, a);
  }

  static bool _ayni(Aliskanlik x, Aliskanlik y) =>
      x.emoji == y.emoji && x.ad == y.ad && x.hedef == y.hedef && x.birim == y.birim;

  // Alanlardan yeni hali çıkarır; geçersiz alan eski haline döner (uyar: true ise mesaj gösterilir)
  Aliskanlik? _yeniHali({required bool uyar}) {
    final a = widget.aliskanlik;
    final emoji = _emoji.text.trim();
    final ad = _ad.text.trim();
    final hedef = int.tryParse(_hedef.text.trim());
    String? hata;
    if (ad.isEmpty) {
      hata = 'Alışkanlık adı boş olamaz.';
      if (uyar) _ad.text = a.ad;
    }
    if (hedef == null || hedef < 1) {
      hata ??= 'Hedef en az 1 olmalı.';
      if (uyar) _hedef.text = '${a.hedef}';
    }
    if (emoji.isEmpty && uyar) _emoji.text = a.emoji;
    if (hata != null) {
      if (uyar) _mesajlar.showSnackBar(SnackBar(content: Text(hata)));
      return null;
    }
    return a.kopyala(emoji: emoji.isEmpty ? a.emoji : emoji, ad: ad, hedef: hedef, birim: _birim.text.trim());
  }

  void _kaydet() {
    final yeni = _yeniHali(uyar: true);
    if (yeni == null || !_degisti(yeni)) return;
    _sonGonderilen = yeni;
    _gonder(_depo, _mesajlar, yeni);
  }

  static Future<void> _gonder(AliskanlikDeposu depo, ScaffoldMessengerState mesajlar, Aliskanlik yeni) async {
    try {
      await depo.aliskanlikGuncelle(yeni);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  Future<void> _sil() async {
    final a = widget.aliskanlik;
    final onay = await silmeOnayiIste(
      context,
      baslik: 'Alışkanlık silinsin mi?',
      vurgu: '${a.emoji} ${a.ad}',
      aciklama: 've bütün günlerin miktarları silinir. Bu işlem geri alınamaz.',
    );
    if (!onay) return;
    try {
      await _depo.aliskanlikSil(a.id);
    } on ApiHatasi catch (hata) {
      _mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context) {
    const griKutu = BoxDecoration(color: Renkler.acikGriZemin, borderRadius: BorderRadius.all(Radius.circular(12)));

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Column(
        children: [
          Row(
            children: [
              EmojiAlani(denetleyici: _emoji, odak: _odaklar[0], boyut: 52, yaziBoyutu: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 44,
                  decoration: griKutu,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.centerLeft,
                  child: TextField(
                    controller: _ad,
                    focusNode: _odaklar[1],
                    textInputAction: TextInputAction.done,
                    inputFormatters: [LengthLimitingTextInputFormatter(40)],
                    onSubmitted: (_) => _odaklar[1].unfocus(),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                    decoration: Tema.sadeAlan(ipucu: 'Alışkanlık adı'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: 'Alışkanlığı sil',
                child: Material(
                  color: const Color(0xFFFBEDEC),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: _sil,
                    customBorder: const CircleBorder(),
                    child: const SizedBox.square(
                      dimension: 40,
                      child: Center(child: CizgiIkon(Ikonlar.cop, boyut: 18, renk: Renkler.hata)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 64),
            child: Row(
              children: [
                const Text('Hedef', style: TextStyle(fontSize: 13, color: Renkler.griMetin)),
                const SizedBox(width: 8),
                Container(
                  width: 64,
                  height: 38,
                  decoration: griKutu.copyWith(borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: TextField(
                    controller: _hedef,
                    focusNode: _odaklar[2],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                    onSubmitted: (_) => _odaklar[2].unfocus(),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Renkler.koyuMetin),
                    decoration: Tema.sadeAlan(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 38,
                    decoration: griKutu.copyWith(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    child: TextField(
                      controller: _birim,
                      focusNode: _odaklar[3],
                      textInputAction: TextInputAction.done,
                      inputFormatters: [LengthLimitingTextInputFormatter(20)],
                      onSubmitted: (_) => _odaklar[3].unfocus(),
                      style: const TextStyle(fontSize: 14, color: Renkler.koyuMetin),
                      decoration: Tema.sadeAlan(
                        ipucu: 'birim (sayfa, bardak...)',
                        ipucuStili: TextStyle(fontSize: 14, color: Renkler.griMetin.withValues(alpha: 0.7)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BosDurum extends StatelessWidget {
  const _BosDurum();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const KesikliKenar(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(color: Renkler.arkaPlan, borderRadius: BorderRadius.circular(20)),
        child: const Text(
          'Henüz alışkanlık yok. Kalem simgesine basıp ekleyebilirsin.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.4, color: Renkler.griMetin),
        ),
      ),
    );
  }
}

class _EkleButonu extends StatelessWidget {
  final bool yukleniyor;
  final VoidCallback onTap;

  const _EkleButonu({required this.yukleniyor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Material(
        color: Renkler.arkaPlan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Renkler.kenarlik),
        ),
        child: InkWell(
          onTap: yukleniyor ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 56,
            child: Center(
              child: yukleniyor
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Renkler.lacivert),
                    )
                  : const Text(
                      'Alışkanlık ekle',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
