import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modeller/aliskanlik.dart';
import '../modeller/gorev.dart';
import '../modeller/plan.dart';
import '../servisler/aliskanlik_deposu.dart';
import '../servisler/api_servisi.dart';
import '../servisler/gorev_deposu.dart';
import '../servisler/not_deposu.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'emoji_alani.dart';
import 'gunluk_not.dart' show GunlukNot, NotSayaci;

// Alt menüdeki + ile açılan "Genel ekleme" penceresi.
// Önce ne ekleneceği seçilir, sonra o türün formu doldurulur.
class GenelEkleme extends StatefulWidget {
  // Formun başlangıçta seçili günü (ekranda görünen gün)
  final DateTime baslangicGunu;
  // Kayıt eklenince, eklendiği günle çağrılır
  final ValueChanged<DateTime> eklendi;

  const GenelEkleme({super.key, required this.baslangicGunu, required this.eklendi});

  @override
  State<GenelEkleme> createState() => _GenelEklemeState();
}

class _GenelEklemeState extends State<GenelEkleme> {
  // null: tür seçme adımı; 'plan', 'yapilacak', 'haftalik', 'aliskanlik' ya da 'not': o türün formu
  String? _secilenTur;

  Widget _adim() {
    void geri() => setState(() => _secilenTur = null);

    switch (_secilenTur) {
      case 'plan':
        return _PlanFormu(baslangicGunu: widget.baslangicGunu, geri: geri, eklendi: widget.eklendi);
      case 'aliskanlik':
        return _AliskanlikFormu(gun: widget.baslangicGunu, geri: geri, eklendi: widget.eklendi);
      case 'not':
        return _NotFormu(baslangicGunu: widget.baslangicGunu, geri: geri, eklendi: widget.eklendi);
      case 'yapilacak':
      case 'haftalik':
        return _YapilacakFormu(
          key: ValueKey(_secilenTur),
          haftalik: _secilenTur == 'haftalik',
          baslangicGunu: widget.baslangicGunu,
          geri: geri,
          eklendi: widget.eklendi,
        );
      default:
        return _TurSecimi(turSecildi: (tur) => setState(() => _secilenTur = tur));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Renkler.kenarlik),
        boxShadow: const [BoxShadow(color: Color(0x120E1424), blurRadius: 30, offset: Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: _adim(),
    );
  }
}

// 1. adım: "Ne eklemek istersin?"
class _TurSecimi extends StatelessWidget {
  final ValueChanged<String> turSecildi;

  const _TurSecimi({required this.turSecildi});

  @override
  Widget build(BuildContext context) {
    final mesajlar = ScaffoldMessenger.of(context);

    void sec(String tur) {
      // Açık bildirim formdaki "Ekle" butonunun üstünü kapatmasın
      mesajlar.hideCurrentSnackBar();
      turSecildi(tur);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      children: [
        Text('Ne eklemek istersin?', style: Tema.baslik(boyut: 26).copyWith(height: 1.1, color: Renkler.koyuMetin)),
        const SizedBox(height: 6),
        const Text(
          'Önce ne ekleyeceğini seç, sonra ayrıntıları doldur.',
          style: TextStyle(fontSize: 14, height: 1.4, color: Renkler.griMetin),
        ),
        const SizedBox(height: 18),
        _TurKarti(
          ikon: Icons.schedule_rounded,
          zemin: const Color(0xFFDCE6FB),
          baslik: 'Gün planı',
          aciklama: 'Belirli bir güne saatli plan ekle',
          onTap: () => sec('plan'),
        ),
        _TurKarti(
          ikon: Icons.check_rounded,
          zemin: const Color(0xFFEEF1F5),
          baslik: 'Yapılacak',
          aciklama: 'Bir güne görev veya yeni grup ekle',
          onTap: () => sec('yapilacak'),
        ),
        _TurKarti(
          ikon: Icons.calendar_month_outlined,
          zemin: Renkler.haftalikZemin,
          baslik: 'Haftalık yapılacak',
          aciklama: 'Tüm haftaya yayılan bir görev ekle',
          onTap: () => sec('haftalik'),
        ),
        _TurKarti(
          ikon: Icons.autorenew_rounded,
          zemin: const Color(0xFFE4EFD5),
          baslik: 'Alışkanlık',
          aciklama: 'Her gün takip edeceğin yeni bir alışkanlık',
          onTap: () => sec('aliskanlik'),
        ),
        _TurKarti(
          ikon: Icons.sticky_note_2_outlined,
          zemin: const Color(0xFFFFF0D2),
          baslik: 'Günlük not',
          aciklama: 'O güne dair kendine bir not bırak',
          onTap: () => sec('not'),
        ),
      ],
    );
  }
}

class _TurKarti extends StatelessWidget {
  final IconData ikon;
  final Color zemin;
  final String baslik;
  final String aciklama;
  final VoidCallback onTap;

  const _TurKarti({
    required this.ikon,
    required this.zemin,
    required this.baslik,
    required this.aciklama,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Renkler.arkaPlan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Renkler.kenarlik),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)),
                  child: Icon(ikon, size: 24, color: Renkler.lacivert),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        baslik,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        aciklama,
                        style: const TextStyle(fontSize: 12.5, height: 1.3, color: Renkler.griMetin),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 22, color: Renkler.griMetin),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 2. adım: plan formu (gün, başlık, yer veya not, saatler, renk)
class _PlanFormu extends StatefulWidget {
  final DateTime baslangicGunu;
  final VoidCallback geri;
  final ValueChanged<DateTime> eklendi;

  const _PlanFormu({required this.baslangicGunu, required this.geri, required this.eklendi});

  @override
  State<_PlanFormu> createState() => _PlanFormuState();
}

class _PlanFormuState extends State<_PlanFormu> {
  static const _renkler = [
    ('#B9CCF5', 'Mavi'),
    ('#FFD08A', 'Sarı'),
    ('#CFE3B4', 'Yeşil'),
    ('#F6B79A', 'Turuncu'),
  ];

  final _baslik = TextEditingController();
  final _not = TextEditingController();
  late DateTime _gun = widget.baslangicGunu;
  String _baslangic = '09:00';
  String _bitis = '10:00';
  String _renk = '#CFE3B4';
  String? _saatHatasi;
  bool _gonderiliyor = false;

  @override
  void initState() {
    super.initState();
    // "Ekle" butonu başlık yazılınca etkinleşir
    _baslik.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _baslik.dispose();
    _not.dispose();
    super.dispose();
  }

  bool get _gecerli => _baslik.text.trim().isNotEmpty;

  Future<void> _saatSec({required bool baslangicMi}) async {
    final parcalar = (baslangicMi ? _baslangic : _bitis).split(':');
    final secilen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parcalar[0]), minute: int.parse(parcalar[1])),
      helpText: baslangicMi ? 'Başlangıç saati' : 'Bitiş saati',
      cancelText: 'Vazgeç',
      confirmText: 'Tamam',
      hourLabelText: 'Saat',
      minuteLabelText: 'Dakika',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (secilen == null || !mounted) return;

    final saat = '${secilen.hour.toString().padLeft(2, '0')}:${secilen.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (baslangicMi) {
        _baslangic = saat;
      } else {
        _bitis = saat;
      }
      _saatHatasi = null;
    });
  }

  Future<void> _ekle() async {
    // Saatler "09:00" biçiminde; yazı olarak karşılaştırmak yeterli
    if (_bitis.compareTo(_baslangic) <= 0) {
      setState(() => _saatHatasi = 'Bitiş saati başlangıç saatinden sonra olmalı.');
      return;
    }

    final depo = context.read<PlanDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _gonderiliyor = true);
    try {
      await depo.planEkle(
        Plan(
          id: 0,
          tarih: _gun,
          baslangic: _baslangic,
          bitis: _bitis,
          baslik: _baslik.text.trim(),
          aciklama: _not.text.trim().isEmpty ? null : _not.text.trim(),
          renk: _renk,
          tamamlandi: false,
        ),
      );
      widget.eklendi(_gun);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            children: [
              _FormBasligi(baslik: 'Gün planı', geri: widget.geri),
              const SizedBox(height: 18),
              _GunSecici(gun: _gun, gunSecildi: (gun) => setState(() => _gun = gun)),
              const SizedBox(height: 18),
              const _Etiket('Plan başlığı'),
              const SizedBox(height: 6),
              _Alan(denetleyici: _baslik, ipucu: 'Örn. Proje toplantısı', kalinlik: FontWeight.w700, enFazla: 200),
              const SizedBox(height: 18),
              const _Etiket('Yer veya not'),
              const SizedBox(height: 6),
              _Alan(denetleyici: _not, ipucu: 'İsteğe bağlı', enFazla: 500),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _SaatAlani(
                      etiket: 'Başlangıç',
                      saat: _baslangic,
                      onTap: () => _saatSec(baslangicMi: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SaatAlani(etiket: 'Bitiş', saat: _bitis, onTap: () => _saatSec(baslangicMi: false)),
                  ),
                ],
              ),
              if (_saatHatasi != null) ...[
                const SizedBox(height: 6),
                Text(_saatHatasi!, style: const TextStyle(fontSize: 12, color: Renkler.hata)),
              ],
              const SizedBox(height: 18),
              const _Etiket('Renk'),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (kod, ad) in _renkler) ...[
                    _RenkSecenegi(
                      renk: Renkler.planZemin(kod),
                      ad: ad,
                      secili: _renk == kod,
                      onTap: () => setState(() => _renk = kod),
                    ),
                    const SizedBox(width: 12),
                  ],
                ],
              ),
            ],
          ),
        ),
        _GonderAlani(gecerli: _gecerli, yukleniyor: _gonderiliyor, onPressed: _ekle),
      ],
    );
  }
}

// 2. adım: "Yapılacak" (gün, metin, grup) ya da "Haftalık yapılacak" (hafta, metin) formu
class _YapilacakFormu extends StatefulWidget {
  final bool haftalik;
  final DateTime baslangicGunu;
  final VoidCallback geri;
  final ValueChanged<DateTime> eklendi;

  const _YapilacakFormu({
    super.key,
    required this.haftalik,
    required this.baslangicGunu,
    required this.geri,
    required this.eklendi,
  });

  @override
  State<_YapilacakFormu> createState() => _YapilacakFormuState();
}

class _YapilacakFormuState extends State<_YapilacakFormu> {
  // Grup seçimi: null "Grupsuz", -1 "+ Yeni grup", diğerleri grubun numarası
  static const _yeniGrup = -1;

  final _metin = TextEditingController();
  final _yeniGrupAdi = TextEditingController();
  late DateTime _gun = widget.baslangicGunu;
  int? _grup;
  bool _gonderiliyor = false;

  @override
  void initState() {
    super.initState();
    // "Ekle" butonu metin (ve yeni grupta grup adı) yazılınca etkinleşir
    _metin.addListener(() => setState(() {}));
    _yeniGrupAdi.addListener(() => setState(() {}));
    // Grup seçenekleri için seçili günün grupları gerekir
    if (!widget.haftalik) context.read<GorevDeposu>().yukle(_gun);
  }

  @override
  void dispose() {
    _metin.dispose();
    _yeniGrupAdi.dispose();
    super.dispose();
  }

  bool get _gecerli =>
      _metin.text.trim().isNotEmpty && (_grup != _yeniGrup || _yeniGrupAdi.text.trim().isNotEmpty);

  void _gunSecildi(DateTime gun) {
    setState(() {
      _gun = gun;
      // Gruplar güne ait olduğu için gün değişince seçim "Grupsuz"a döner
      _grup = null;
    });
    if (!widget.haftalik) context.read<GorevDeposu>().yukle(gun);
  }

  Future<void> _ekle() async {
    final depo = context.read<GorevDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    final metin = _metin.text.trim();
    setState(() => _gonderiliyor = true);
    try {
      if (widget.haftalik) {
        await depo.gorevEkle(metin: metin, gun: _gun, haftalik: true);
      } else if (_grup == _yeniGrup) {
        final grup = await depo.grupEkle(_gun, _yeniGrupAdi.text.trim());
        await depo.gorevEkle(metin: metin, gun: _gun, grupId: grup.id);
      } else {
        await depo.gorevEkle(metin: metin, gun: _gun, grupId: _grup);
      }
      widget.eklendi(_gun);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gruplar = widget.haftalik ? null : context.watch<GorevDeposu>().gunGruplari(_gun);
    final adliGruplar = [for (final g in gruplar ?? const <GorevGrubu>[]) if (!g.grupsuz) g];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            children: [
              _FormBasligi(baslik: widget.haftalik ? 'Haftalık yapılacak' : 'Yapılacak', geri: widget.geri),
              const SizedBox(height: 18),
              _GunSecici(gun: _gun, gunSecildi: _gunSecildi, yalnizcaHafta: widget.haftalik),
              const SizedBox(height: 18),
              const _Etiket('Yapılacak'),
              const SizedBox(height: 6),
              _Alan(
                denetleyici: _metin,
                ipucu: widget.haftalik ? 'Örn. Camları sil' : 'Örn. Faturayı öde',
                kalinlik: FontWeight.w600,
                enFazla: 200,
              ),
              if (!widget.haftalik) ...[
                const SizedBox(height: 18),
                const _Etiket('Grup'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _GrupCipi(yazi: 'Grupsuz', secili: _grup == null, onTap: () => setState(() => _grup = null)),
                    for (final grup in adliGruplar)
                      _GrupCipi(
                        yazi: grup.ad!,
                        secili: _grup == grup.id,
                        onTap: () => setState(() => _grup = grup.id),
                      ),
                    _GrupCipi(
                      yazi: '+ Yeni grup',
                      secili: _grup == _yeniGrup,
                      onTap: () => setState(() => _grup = _yeniGrup),
                    ),
                  ],
                ),
                if (_grup == _yeniGrup) ...[
                  const SizedBox(height: 8),
                  _Alan(denetleyici: _yeniGrupAdi, ipucu: 'Yeni grubun adı', enFazla: 100, yukseklik: 44),
                ],
              ],
            ],
          ),
        ),
        _GonderAlani(gecerli: _gecerli, yukleniyor: _gonderiliyor, onPressed: _ekle),
      ],
    );
  }
}

// 2. adım: "Alışkanlık" formu (emoji, ad, günlük hedef, birim). Alışkanlık her gün takip edildiği için
// gün seçici yoktur; eklenince pencere kapanır ve Gün sekmesine dönülür.
class _AliskanlikFormu extends StatefulWidget {
  // Pencere açılmadan önce Gün sekmesinde görünen gün (eklenince oraya dönülür)
  final DateTime gun;
  final VoidCallback geri;
  final ValueChanged<DateTime> eklendi;

  const _AliskanlikFormu({required this.gun, required this.geri, required this.eklendi});

  @override
  State<_AliskanlikFormu> createState() => _AliskanlikFormuState();
}

class _AliskanlikFormuState extends State<_AliskanlikFormu> {
  final _emoji = TextEditingController(text: '⭐');
  final _ad = TextEditingController();
  final _hedef = TextEditingController(text: '10');
  final _birim = TextEditingController();
  bool _gonderiliyor = false;

  @override
  void initState() {
    super.initState();
    // "Ekle" butonu ad yazılınca ve hedef en az 1 olunca etkinleşir
    for (final d in [_emoji, _ad, _hedef]) {
      d.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final d in [_emoji, _ad, _hedef, _birim]) {
      d.dispose();
    }
    super.dispose();
  }

  int? get _hedefSayisi => int.tryParse(_hedef.text.trim());

  bool get _gecerli => _ad.text.trim().isNotEmpty && (_hedefSayisi ?? 0) >= 1;

  Future<void> _ekle() async {
    final depo = context.read<AliskanlikDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    final emoji = _emoji.text.trim();
    setState(() => _gonderiliyor = true);
    try {
      await depo.aliskanlikEkle(
        Aliskanlik(
          id: 0,
          // Emoji silinip boş bırakılırsa yıldız kullanılır
          emoji: emoji.isEmpty ? '⭐' : emoji,
          ad: _ad.text.trim(),
          hedef: _hedefSayisi!,
          birim: _birim.text.trim(),
        ),
      );
      widget.eklendi(widget.gun);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            children: [
              _FormBasligi(baslik: 'Alışkanlık', geri: widget.geri),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  EmojiAlani(denetleyici: _emoji, boyut: 60, yaziBoyutu: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Etiket('Alışkanlık adı'),
                        const SizedBox(height: 6),
                        _Alan(
                          denetleyici: _ad,
                          ipucu: 'Örn. Su içtim',
                          kalinlik: FontWeight.w700,
                          enFazla: 40,
                          yukseklik: 44,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Etiket('Hedef'),
                        const SizedBox(height: 6),
                        _Alan(
                          denetleyici: _hedef,
                          ipucu: '',
                          kalinlik: FontWeight.w600,
                          enFazla: 5,
                          yukseklik: 44,
                          sayi: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Etiket('Birim'),
                        const SizedBox(height: 6),
                        _Alan(denetleyici: _birim, ipucu: 'sayfa, bardak, dk...', enFazla: 20, yukseklik: 44),
                      ],
                    ),
                  ),
                ],
              ),
              if (_hedef.text.isNotEmpty && (_hedefSayisi ?? 0) < 1) ...[
                const SizedBox(height: 6),
                const Text('Hedef en az 1 olmalı.', style: TextStyle(fontSize: 12, color: Renkler.hata)),
              ],
            ],
          ),
        ),
        _GonderAlani(gecerli: _gecerli, yukleniyor: _gonderiliyor, onPressed: _ekle),
      ],
    );
  }
}

// 2. adım: "Günlük not" formu (gün, not). Seçilen günün notu varsa alanda hazır gelir ve değiştirilir;
// alan boşaltılıp kaydedilirse not silinir.
class _NotFormu extends StatefulWidget {
  final DateTime baslangicGunu;
  final VoidCallback geri;
  final ValueChanged<DateTime> eklendi;

  const _NotFormu({required this.baslangicGunu, required this.geri, required this.eklendi});

  @override
  State<_NotFormu> createState() => _NotFormuState();
}

class _NotFormuState extends State<_NotFormu> {
  final _not = TextEditingController();
  late DateTime _gun = widget.baslangicGunu;
  bool _gonderiliyor = false;

  @override
  void initState() {
    super.initState();
    // Sayaç yazdıkça güncellenir
    _not.addListener(() => setState(() {}));
    _doldur(_gun);
  }

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  // Günün kayıtlı notunu alana yazar (gün değiştirilince de)
  Future<void> _doldur(DateTime gun) async {
    final depo = context.read<NotDeposu>();
    await depo.yukle(gun);
    if (!mounted || Tarih.gunFarki(gun, _gun) != 0) return;
    _not.text = depo.not(gun) ?? '';
  }

  void _gunSecildi(DateTime gun) {
    setState(() => _gun = gun);
    _doldur(gun);
  }

  Future<void> _kaydet() async {
    final depo = context.read<NotDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _gonderiliyor = true);
    try {
      await depo.kaydet(_gun, _not.text);
      widget.eklendi(_gun);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            children: [
              _FormBasligi(baslik: 'Günlük not', geri: widget.geri),
              const SizedBox(height: 18),
              _GunSecici(gun: _gun, gunSecildi: _gunSecildi),
              const SizedBox(height: 18),
              const _Etiket('Not'),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(color: Renkler.acikGriZemin, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 140),
                      child: TextField(
                        controller: _not,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        inputFormatters: [LengthLimitingTextInputFormatter(GunlukNot.enFazla)],
                        style: const TextStyle(fontSize: 15, height: 1.5, color: Renkler.koyuMetin),
                        decoration: Tema.sadeAlan(
                          ipucu: 'Bugün nasıl geçti? Kendine bir not bırak...',
                          ipucuStili: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: Renkler.griMetin.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    NotSayaci(uzunluk: _not.text.characters.length),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Not formu her zaman gönderilebilir (boş not, günün notunu siler)
        _GonderAlani(gecerli: true, yukleniyor: _gonderiliyor, onPressed: _kaydet, yazi: 'Notu kaydet'),
      ],
    );
  }
}

// Formların üstü: geri butonu ve türün adı
class _FormBasligi extends StatelessWidget {
  final String baslik;
  final VoidCallback geri;

  const _FormBasligi({required this.baslik, required this.geri});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _GeriButonu(onTap: geri),
        const SizedBox(width: 12),
        Expanded(
          child: Text(baslik, style: Tema.baslik(boyut: 24).copyWith(height: 1.1, color: Renkler.koyuMetin)),
        ),
      ],
    );
  }
}

// Gün seçici: üstte hafta aralığı ve oklar, altında haftanın 7 günü.
// yalnizcaHafta: haftalık yapılacakta gün çipleri gösterilmez, yalnızca hafta seçilir.
class _GunSecici extends StatelessWidget {
  final DateTime gun;
  final ValueChanged<DateTime> gunSecildi;
  final bool yalnizcaHafta;

  const _GunSecici({required this.gun, required this.gunSecildi, this.yalnizcaHafta = false});

  @override
  Widget build(BuildContext context) {
    final pazartesi = Tarih.haftaBasi(gun);

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _Etiket(yalnizcaHafta ? 'Hafta' : 'Gün')),
            _KucukOk(
              ikon: Icons.chevron_left_rounded,
              aciklama: 'Önceki hafta',
              onTap: () => gunSecildi(Tarih.gunEkle(gun, -7)),
            ),
            SizedBox(
              width: 120,
              child: Text(
                Tarih.haftaAraligi(pazartesi),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Renkler.lacivert),
              ),
            ),
            _KucukOk(
              ikon: Icons.chevron_right_rounded,
              aciklama: 'Sonraki hafta',
              onTap: () => gunSecildi(Tarih.gunEkle(gun, 7)),
            ),
          ],
        ),
        if (!yalnizcaHafta) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _GunCipi(
                    gun: Tarih.gunEkle(pazartesi, i),
                    secili: Tarih.gunFarki(Tarih.gunEkle(pazartesi, i), gun) == 0,
                    onTap: () => gunSecildi(Tarih.gunEkle(pazartesi, i)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

// Formun altındaki sabit alan: üstte ince çizgi ve "Ekle" butonu.
// Form geçerli değilken buton gri görünür ve dokunmaları almaz.
class _GonderAlani extends StatelessWidget {
  final bool gecerli;
  final bool yukleniyor;
  final VoidCallback onPressed;
  // Not formunda "Notu kaydet", diğerlerinde "Ekle"
  final String yazi;

  const _GonderAlani({
    required this.gecerli,
    required this.yukleniyor,
    required this.onPressed,
    this.yazi = 'Ekle',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      decoration: const BoxDecoration(
        color: Renkler.arkaPlan,
        border: Border(top: BorderSide(color: Renkler.kenarlik)),
      ),
      child: IgnorePointer(
        ignoring: !gecerli,
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: FilledButton(
            onPressed: yukleniyor ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: gecerli ? Renkler.bakir : Renkler.pasifButon,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Renkler.bakir.withValues(alpha: 0.7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            child: yukleniyor
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(yazi),
          ),
        ),
      ),
    );
  }
}

class _GeriButonu extends StatelessWidget {
  final VoidCallback onTap;

  const _GeriButonu({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Geri',
      child: Material(
        color: Renkler.arkaPlan,
        shape: const CircleBorder(side: BorderSide(color: Renkler.kenarlik)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.chevron_left_rounded, size: 22, color: Renkler.koyuMetin),
          ),
        ),
      ),
    );
  }
}

class _Etiket extends StatelessWidget {
  final String yazi;

  const _Etiket(this.yazi);

  @override
  Widget build(BuildContext context) {
    return Text(yazi, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Renkler.griMetin));
  }
}

// Gri zeminli, kenarlıksız yazı alanı
class _Alan extends StatelessWidget {
  final TextEditingController denetleyici;
  final String ipucu;
  final FontWeight kalinlik;
  final int enFazla;
  // Tasarımda alanlar 48 px, yeni grup adı ve alışkanlık alanları 44 px
  final double yukseklik;
  // Alışkanlığın hedefi gibi sayı alanları: ortalı yazılır, yalnızca rakam girilir
  final bool sayi;

  const _Alan({
    required this.denetleyici,
    required this.ipucu,
    required this.enFazla,
    this.kalinlik = FontWeight.w400,
    this.yukseklik = 48,
    this.sayi = false,
  });

  @override
  Widget build(BuildContext context) {
    const kenar = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: denetleyici,
      inputFormatters: [
        if (sayi) FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(enFazla),
      ],
      keyboardType: sayi ? TextInputType.number : null,
      textAlign: sayi ? TextAlign.center : TextAlign.start,
      textInputAction: TextInputAction.next,
      style: TextStyle(fontSize: 15, fontWeight: kalinlik, color: Renkler.koyuMetin),
      decoration: InputDecoration(
        filled: true,
        fillColor: Renkler.acikGriZemin,
        hintText: ipucu,
        hintStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Renkler.griMetin.withValues(alpha: 0.7)),
        constraints: BoxConstraints.tightFor(height: yukseklik),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        border: kenar,
        enabledBorder: kenar,
        focusedBorder: kenar,
      ),
    );
  }
}

class _GrupCipi extends StatelessWidget {
  final String yazi;
  final bool secili;
  final VoidCallback onTap;

  const _GrupCipi({required this.yazi, required this.secili, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: secili,
      child: Material(
        color: secili ? Renkler.lacivert : Renkler.acikGriZemin,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            // widthFactor: 1 → çip yazı kadar genişler, yazı dikeyde ortalanır
            child: Center(
              widthFactor: 1,
              child: Text(
                yazi,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: secili ? Colors.white : Renkler.koyuMetin,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SaatAlani extends StatelessWidget {
  final String etiket;
  final String saat;
  final VoidCallback onTap;

  const _SaatAlani({required this.etiket, required this.saat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Etiket(etiket),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '$etiket saati $saat',
          excludeSemantics: true,
          child: Material(
            color: Renkler.acikGriZemin,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        saat,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Renkler.koyuMetin),
                      ),
                    ),
                    const Icon(Icons.schedule_rounded, size: 18, color: Renkler.griMetin),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KucukOk extends StatelessWidget {
  final IconData ikon;
  final String aciklama;
  final VoidCallback onTap;

  const _KucukOk({required this.ikon, required this.aciklama, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: aciklama,
      child: Material(
        color: Renkler.acikGriZemin,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 32, height: 32, child: Icon(ikon, size: 18, color: Renkler.koyuMetin)),
        ),
      ),
    );
  }
}

class _GunCipi extends StatelessWidget {
  final DateTime gun;
  final bool secili;
  final VoidCallback onTap;

  const _GunCipi({required this.gun, required this.secili, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final yazi = secili ? Colors.white : Renkler.koyuMetin;

    return Semantics(
      button: true,
      selected: secili,
      label: '${gun.day} ${Tarih.ayAdi(gun)}, ${Tarih.gunAdi(gun)}',
      excludeSemantics: true,
      child: Material(
        color: secili ? Renkler.lacivert : Renkler.acikGriZemin,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(Tarih.kisaGunAdi(gun), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: yazi)),
                const SizedBox(height: 4),
                Text('${gun.day}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: yazi)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RenkSecenegi extends StatelessWidget {
  final Color renk;
  final String ad;
  final bool secili;
  final VoidCallback onTap;

  const _RenkSecenegi({required this.renk, required this.ad, required this.secili, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: secili,
      label: ad,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: renk,
            shape: BoxShape.circle,
            // Seçili renkte beyaz boşluk ve lacivert halka
            boxShadow: secili
                ? const [
                    BoxShadow(color: Colors.white, spreadRadius: 2),
                    BoxShadow(color: Renkler.lacivert, spreadRadius: 4),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}
