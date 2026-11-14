import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modeller/plan.dart';
import '../servisler/api_servisi.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'butonlar.dart';

// Alt menüdeki + ile açılan "Genel ekleme" penceresi.
// Önce ne ekleneceği seçilir, sonra o türün formu doldurulur.
// Şimdilik yalnızca "Gün planı" çalışıyor; diğer türler kendi haftalarında açılacak.
class GenelEkleme extends StatefulWidget {
  // Formun başlangıçta seçili günü (ekranda görünen gün)
  final DateTime baslangicGunu;
  // Plan eklenince, eklendiği günle çağrılır
  final ValueChanged<DateTime> eklendi;

  const GenelEkleme({super.key, required this.baslangicGunu, required this.eklendi});

  @override
  State<GenelEkleme> createState() => _GenelEklemeState();
}

class _GenelEklemeState extends State<GenelEkleme> {
  // null: tür seçme adımı; 'plan': plan formu
  String? _secilenTur;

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
      child: _secilenTur == 'plan'
          ? _PlanFormu(
              baslangicGunu: widget.baslangicGunu,
              geri: () => setState(() => _secilenTur = null),
              eklendi: widget.eklendi,
            )
          : _TurSecimi(planSecildi: () => setState(() => _secilenTur = 'plan')),
    );
  }
}

// 1. adım: "Ne eklemek istersin?"
class _TurSecimi extends StatelessWidget {
  final VoidCallback planSecildi;

  const _TurSecimi({required this.planSecildi});

  @override
  Widget build(BuildContext context) {
    final mesajlar = ScaffoldMessenger.of(context);
    void yakinda(String hafta) {
      mesajlar
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Bu özellik $hafta eklenecek.')));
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
          onTap: () {
            // Açık bildirim formdaki "Ekle" butonunun üstünü kapatmasın
            mesajlar.hideCurrentSnackBar();
            planSecildi();
          },
        ),
        _TurKarti(
          ikon: Icons.check_rounded,
          zemin: const Color(0xFFEEF1F5),
          baslik: 'Yapılacak',
          aciklama: 'Bir güne görev veya yeni grup ekle',
          yakindaHaftasi: '5. haftada',
          onTap: () => yakinda('5. haftada'),
        ),
        _TurKarti(
          ikon: Icons.calendar_month_outlined,
          zemin: const Color(0xFFF8ECE3),
          baslik: 'Haftalık yapılacak',
          aciklama: 'Tüm haftaya yayılan bir görev ekle',
          yakindaHaftasi: '5. haftada',
          onTap: () => yakinda('5. haftada'),
        ),
        _TurKarti(
          ikon: Icons.autorenew_rounded,
          zemin: const Color(0xFFE4EFD5),
          baslik: 'Alışkanlık',
          aciklama: 'Her gün takip edeceğin yeni bir alışkanlık',
          yakindaHaftasi: '8. haftada',
          onTap: () => yakinda('8. haftada'),
        ),
        _TurKarti(
          ikon: Icons.sticky_note_2_outlined,
          zemin: const Color(0xFFFFF0D2),
          baslik: 'Günlük not',
          aciklama: 'O güne dair kendine bir not bırak',
          yakindaHaftasi: '6. haftada',
          onTap: () => yakinda('6. haftada'),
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
  // Doluysa tür henüz hazır değil: soluk görünür ve dokununca hangi hafta geleceği söylenir
  final String? yakindaHaftasi;
  final VoidCallback onTap;

  const _TurKarti({
    required this.ikon,
    required this.zemin,
    required this.baslik,
    required this.aciklama,
    required this.onTap,
    this.yakindaHaftasi,
  });

  @override
  Widget build(BuildContext context) {
    final hazir = yakindaHaftasi == null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: hazir ? 1 : 0.5,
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
                          hazir ? aciklama : '$aciklama · $yakindaHaftasi',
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
    final pazartesi = Tarih.haftaBasi(_gun);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            children: [
              Row(
                children: [
                  _GeriButonu(onTap: widget.geri),
                  const SizedBox(width: 12),
                  Text('Gün planı', style: Tema.baslik(boyut: 24).copyWith(height: 1.1, color: Renkler.koyuMetin)),
                ],
              ),
              const SizedBox(height: 18),
              // Gün seçici: üstte hafta aralığı ve oklar, altında haftanın 7 günü
              Row(
                children: [
                  const Expanded(child: _Etiket('Gün')),
                  _KucukOk(
                    ikon: Icons.chevron_left_rounded,
                    aciklama: 'Önceki hafta',
                    onTap: () => setState(() => _gun = Tarih.gunEkle(_gun, -7)),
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
                    onTap: () => setState(() => _gun = Tarih.gunEkle(_gun, 7)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _GunCipi(
                        gun: Tarih.gunEkle(pazartesi, i),
                        secili: Tarih.gunFarki(Tarih.gunEkle(pazartesi, i), _gun) == 0,
                        onTap: () => setState(() => _gun = Tarih.gunEkle(pazartesi, i)),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              const _Etiket('Plan başlığı'),
              const SizedBox(height: 6),
              _Alan(denetleyici: _baslik, ipucu: 'Örn. Proje toplantısı', kalin: true, enFazla: 200),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Opacity(
            // Başlık yazılmadan buton gri görünür ve çalışmaz
            opacity: _gecerli ? 1 : 0.45,
            child: IgnorePointer(
              ignoring: !_gecerli,
              child: AnaButon(yazi: 'Ekle', yukleniyor: _gonderiliyor, onPressed: _ekle),
            ),
          ),
        ),
      ],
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
  final bool kalin;
  final int enFazla;

  const _Alan({required this.denetleyici, required this.ipucu, required this.enFazla, this.kalin = false});

  @override
  Widget build(BuildContext context) {
    const kenar = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: denetleyici,
      inputFormatters: [LengthLimitingTextInputFormatter(enFazla)],
      textInputAction: TextInputAction.next,
      style: TextStyle(fontSize: 15, fontWeight: kalin ? FontWeight.w700 : FontWeight.w400, color: Renkler.koyuMetin),
      decoration: InputDecoration(
        filled: true,
        fillColor: Renkler.acikGriZemin,
        hintText: ipucu,
        hintStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Renkler.griMetin.withValues(alpha: 0.7)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: kenar,
        enabledBorder: kenar,
        focusedBorder: kenar,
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
