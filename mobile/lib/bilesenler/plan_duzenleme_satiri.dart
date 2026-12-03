import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modeller/plan.dart';
import '../servisler/api_servisi.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'kesikli_cerceve.dart';

// Düzenleme modunda bir plan: saatler, ad ve açıklama değiştirilebilir, plan silinebilir.
// Yerleşim normal plan kartıyla aynıdır; açıklama her zaman ikinci satırdadır. Kutunun çerçevesi noktalı açık mavi olur.
// Saatlere dokununca saat seçici açılır. Yazılar, alandan çıkınca ya da "Bitti"ye basınca kaydedilir.
class PlanDuzenlemeSatiri extends StatefulWidget {
  final Plan plan;

  const PlanDuzenlemeSatiri({super.key, required this.plan});

  @override
  State<PlanDuzenlemeSatiri> createState() => _PlanDuzenlemeSatiriState();
}

class _PlanDuzenlemeSatiriState extends State<PlanDuzenlemeSatiri> {
  late final TextEditingController _baslik = TextEditingController(text: widget.plan.baslik);
  late final TextEditingController _aciklama = TextEditingController(text: widget.plan.aciklama ?? '');
  final FocusNode _baslikOdagi = FocusNode();
  final FocusNode _aciklamaOdagi = FocusNode();

  // Satır kapanırken de kaydedebilmek için baştan alınır (kapanırken context kullanılamaz)
  late PlanDeposu _depo;
  late ScaffoldMessengerState _mesajlar;
  // Aynı değişiklik iki kez gönderilmesin diye son gönderilen hali
  Plan? _sonGonderilen;

  @override
  void initState() {
    super.initState();
    _baslikOdagi.addListener(_odakDegisti);
    _aciklamaOdagi.addListener(_odakDegisti);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _depo = context.read<PlanDeposu>();
    _mesajlar = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    // "Bitti"ye basılınca satır kapanır; yazılan ama kaydedilmeyen değişiklik varsa gönderilir
    final yeni = _yazilanPlan(widget.plan);
    if (yeni != null && _degisti(yeni)) {
      _sonGonderilen = yeni;
      WidgetsBinding.instance.addPostFrameCallback((_) => _gonder(yeni));
    }
    _baslik.dispose();
    _aciklama.dispose();
    _baslikOdagi.dispose();
    _aciklamaOdagi.dispose();
    super.dispose();
  }

  void _odakDegisti() {
    if (!_baslikOdagi.hasFocus && !_aciklamaOdagi.hasFocus) _kaydet();
  }

  // Yazı alanlarındaki ad ve açıklamayla yeni plan; ad boşsa null
  Plan? _yazilanPlan(Plan temel) {
    final baslik = _baslik.text.trim();
    if (baslik.isEmpty) return null;
    return temel.copyWith(baslik: baslik, aciklama: _aciklama.text.trim());
  }

  bool _degisti(Plan yeni) {
    bool ayni(Plan a, Plan b) =>
        a.baslangic == b.baslangic &&
        a.bitis == b.bitis &&
        a.baslik == b.baslik &&
        (a.aciklama ?? '') == (b.aciklama ?? '');
    if (ayni(yeni, widget.plan)) return false;
    return _sonGonderilen == null || !ayni(yeni, _sonGonderilen!);
  }

  void _kaydet({String? baslangic, String? bitis}) {
    final temel = widget.plan.copyWith(baslangic: baslangic, bitis: bitis);
    final yeni = _yazilanPlan(temel);
    if (yeni == null) {
      // Ad boş bırakılamaz; eski adı geri yazıyoruz
      _baslik.text = widget.plan.baslik;
      _mesajlar.showSnackBar(const SnackBar(content: Text('Plan adı boş olamaz.')));
      return;
    }
    if (!_degisti(yeni)) return;
    _sonGonderilen = yeni;
    _gonder(yeni);
  }

  Future<void> _gonder(Plan yeni) async {
    try {
      await _depo.guncelle(yeni);
    } on ApiHatasi catch (hata) {
      _sonGonderilen = null;
      _mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  Future<void> _saatSec({required bool baslangicMi}) async {
    final mevcut = baslangicMi ? widget.plan.baslangic : widget.plan.bitis;
    final parcalar = mevcut.split(':');

    final secilen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(parcalar[0]), minute: int.parse(parcalar[1])),
      helpText: baslangicMi ? 'Başlangıç saati' : 'Bitiş saati',
      cancelText: 'Vazgeç',
      confirmText: 'Tamam',
      hourLabelText: 'Saat',
      minuteLabelText: 'Dakika',
      // 24 saatlik gösterim (ÖÖ/ÖS olmadan)
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (secilen == null || !mounted) return;

    final saat = '${secilen.hour.toString().padLeft(2, '0')}:${secilen.minute.toString().padLeft(2, '0')}';
    final baslangic = baslangicMi ? saat : widget.plan.baslangic;
    final bitis = baslangicMi ? widget.plan.bitis : saat;
    if (bitis.compareTo(baslangic) <= 0) {
      _mesajlar.showSnackBar(const SnackBar(content: Text('Bitiş saati başlangıç saatinden sonra olmalı.')));
      return;
    }
    _kaydet(baslangic: baslangic, bitis: bitis);
  }

  Future<void> _sil() async {
    try {
      await _depo.sil(widget.plan);
    } on ApiHatasi catch (hata) {
      _mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final yazi = plan.yaziRengi;
    final baslikStili = const TextStyle(
      fontSize: 16,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: Renkler.koyuMetin,
    );
    final aciklamaStili = TextStyle(fontSize: 13, height: 1.3, color: yazi);

    // Yerleşim, normal görünümdeki plan kartıyla (PlanKarti) birebir aynıdır;
    // yalnızca yazılar düzenlenebilir olur ve sağdaki onay kutusunun yerine çöp kutusu gelir
    return KesikliCerceve(
      acik: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
        decoration: BoxDecoration(color: plan.zeminRengi, borderRadius: BorderRadius.circular(16)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 44,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SaatYazisi(
                      saat: plan.baslangic,
                      etiket: 'Başlangıç saati',
                      stil: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: yazi),
                      onTap: () => _saatSec(baslangicMi: true),
                    ),
                    _SaatYazisi(
                      saat: plan.bitis,
                      etiket: 'Bitiş saati',
                      stil: TextStyle(fontSize: 13, color: yazi.withValues(alpha: 0.75)),
                      onTap: () => _saatSec(baslangicMi: false),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(width: 1, margin: const EdgeInsets.symmetric(vertical: 6), color: yazi.withValues(alpha: 0.3)),
              const SizedBox(width: 12),
              Expanded(
                // Sütunun başlık dışındaki boş yerlerine dokununca da açıklama alanı açılır
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _aciklamaOdagi.requestFocus(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _yaziAlani(
                          denetleyici: _baslik,
                          odak: _baslikOdagi,
                          ipucu: 'Plan adı',
                          enFazla: 200,
                          stil: baslikStili,
                        ),
                        // Tasarımdaki gibi açıklama her zaman başlığın altında ikinci satırdır;
                        // açıklaması olmayan planda soluk "Açıklama" yazısı görünür
                        const SizedBox(height: 2),
                        _yaziAlani(
                          denetleyici: _aciklama,
                          odak: _aciklamaOdagi,
                          ipucu: 'Açıklama',
                          enFazla: 500,
                          stil: aciklamaStili,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Center(
                child: Semantics(
                  button: true,
                  label: 'Planı sil',
                  excludeSemantics: true,
                  child: Tooltip(
                    message: 'Planı sil',
                    child: InkResponse(
                      onTap: _sil,
                      radius: 22,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.delete_outline_rounded, size: 26, color: Renkler.hata),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _yaziAlani({
    required TextEditingController denetleyici,
    required FocusNode odak,
    required String ipucu,
    required int enFazla,
    required TextStyle stil,
  }) {
    return TextField(
      controller: denetleyici,
      focusNode: odak,
      style: stil,
      textInputAction: TextInputAction.done,
      inputFormatters: [LengthLimitingTextInputFormatter(enFazla)],
      onSubmitted: (_) => _kaydet(),
      decoration: Tema.sadeAlan(
        ipucu: ipucu,
        ipucuStili: stil.copyWith(fontWeight: FontWeight.w400, color: Renkler.griMetin.withValues(alpha: 0.8)),
      ),
    );
  }
}

// Dokununca saat seçiciyi açan saat yazısı; normal görünümdeki saatle aynı yerde ve boyutta durur
class _SaatYazisi extends StatelessWidget {
  final String saat;
  final String etiket;
  final TextStyle stil;
  final VoidCallback onTap;

  const _SaatYazisi({required this.saat, required this.etiket, required this.stil, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$etiket $saat',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Text(saat, style: stil),
      ),
    );
  }
}
