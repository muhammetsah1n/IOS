import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modeller/liste.dart';
import '../servisler/api_servisi.dart';
import '../servisler/liste_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';

// API hatasını alttaki bildirimle gösterir
Future<void> _hataGoster(BuildContext context, Future<void> Function() islem) async {
  final mesajlar = ScaffoldMessenger.of(context);
  try {
    await islem();
  } on ApiHatasi catch (hata) {
    mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
  }
}

// Aylık görünümdeki bir liste kartı (İzlediklerim, Okuduklarım ya da kullanıcının listesi).
// Kalem butonuyla düzenleme açılır: üstte ekleme satırı çıkar, noktalar aynı boyut ve renkte × olur.
class ListeKarti extends StatelessWidget {
  final Liste liste;
  final bool duzenleniyor;
  final VoidCallback duzenlemeDegisti;

  const ListeKarti({super.key, required this.liste, required this.duzenleniyor, required this.duzenlemeDegisti});

  @override
  Widget build(BuildContext context) {
    final depo = context.read<ListeDeposu>();
    final renk = liste.noktaRengi;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Renkler.kenarlik),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    liste.ad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Tema.baslik(boyut: 16, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
                  ),
                ),
                const SizedBox(width: 8),
                KalemButonu(
                  aciklama: '${liste.ad} listesini düzenle',
                  acik: duzenleniyor,
                  onTap: duzenlemeDegisti,
                ),
              ],
            ),
          ),
          if (duzenleniyor) _EklemeSatiri(key: ValueKey('ekle-${liste.id}'), liste: liste),
          if (liste.ogeler.isEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: liste.varsayilan ? 52 : 44),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text('Henüz bir şey eklenmedi', style: TextStyle(fontSize: 13, color: Renkler.griMetin)),
              ),
            ),
          for (final oge in liste.ogeler)
            ConstrainedBox(
              key: ValueKey('oge-${oge.id}'),
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  if (duzenleniyor)
                    _SilmeIsareti(
                      renk: renk,
                      aciklama: '${oge.baslik} öğesini sil',
                      onTap: () => _hataGoster(context, () => depo.ogeSil(liste, oge)),
                    )
                  else
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: renk, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        oge.baslik,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.25,
                          fontWeight: FontWeight.w500,
                          color: Renkler.koyuMetin,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Kullanıcının açtığı listeler silinebilir; İzlediklerim ve Okuduklarım her ay vardır
          if (duzenleniyor && !liste.varsayilan)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _hataGoster(context, () => depo.listeSil(liste)),
                style: TextButton.styleFrom(
                  foregroundColor: Renkler.hata,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Listeyi sil'),
              ),
            ),
        ],
      ),
    );
  }
}

// Kartların başlığındaki 32 px'lik yuvarlak kalem butonu; açıkken zemini koyulaşır
class KalemButonu extends StatelessWidget {
  final String aciklama;
  final bool acik;
  final VoidCallback onTap;

  const KalemButonu({super.key, required this.aciklama, required this.acik, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: acik,
      label: aciklama,
      excludeSemantics: true,
      child: Tooltip(
        message: aciklama,
        child: SizedBox(
          width: 32,
          height: 32,
          // Dokunma alanı görünmez şekilde 44 px'e genişletilir
          child: OverflowBox(
            maxWidth: 44,
            maxHeight: 44,
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: acik ? Renkler.aktifDugmeZemini : Renkler.acikGriZemin,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_outlined, size: 16, color: Renkler.koyuMetin),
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

// Düzenlemede noktanın yerine gelen, aynı boyutta ve aynı renkte × işareti.
// Dokunma alanı görünmez şekilde 44 px'e genişletilir; yazılar yerinden oynamaz.
class _SilmeIsareti extends StatelessWidget {
  final Color renk;
  final String aciklama;
  final VoidCallback onTap;

  const _SilmeIsareti({required this.renk, required this.aciklama, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: aciklama,
      excludeSemantics: true,
      child: SizedBox(
        width: 8,
        height: 8,
        child: OverflowBox(
          maxWidth: 44,
          maxHeight: 44,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: CustomPaint(size: const Size(8, 8), painter: _CarpiCizimi(renk))),
            ),
          ),
        ),
      ),
    );
  }
}

class _CarpiCizimi extends CustomPainter {
  final Color renk;

  const _CarpiCizimi(this.renk);

  @override
  void paint(Canvas canvas, Size size) {
    final kalem = Paint()
      ..color = renk
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(1, 1), Offset(size.width - 1, size.height - 1), kalem);
    canvas.drawLine(Offset(size.width - 1, 1), Offset(1, size.height - 1), kalem);
  }

  @override
  bool shouldRepaint(_CarpiCizimi eski) => eski.renk != renk;
}

// Düzenlemedeki ekleme satırı: "Başlık" alanı ve küçük tik butonu.
// Eklenince alan boşalır ve açık kalır; art arda eklenebilir.
class _EklemeSatiri extends StatefulWidget {
  final Liste liste;

  const _EklemeSatiri({super.key, required this.liste});

  @override
  State<_EklemeSatiri> createState() => _EklemeSatiriState();
}

class _EklemeSatiriState extends State<_EklemeSatiri> {
  final _baslik = TextEditingController();
  final _odak = FocusNode();
  bool _gonderiliyor = false;

  @override
  void dispose() {
    _baslik.dispose();
    _odak.dispose();
    super.dispose();
  }

  Future<void> _ekle() async {
    final baslik = _baslik.text.trim();
    if (baslik.isEmpty) {
      _odak.requestFocus();
      return;
    }
    if (_gonderiliyor) return;

    final depo = context.read<ListeDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _gonderiliyor = true);
    try {
      await depo.ogeEkle(widget.liste, baslik);
      _baslik.clear();
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) {
        setState(() => _gonderiliyor = false);
        _odak.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const kenar = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Renkler.girisKenarlik),
    );

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _baslik,
            focusNode: _odak,
            autofocus: true,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            onSubmitted: (_) => _ekle(),
            style: const TextStyle(fontSize: 14, color: Renkler.koyuMetin),
            decoration: InputDecoration(
              hintText: 'Başlık',
              hintStyle: TextStyle(fontSize: 14, color: Renkler.griMetin.withValues(alpha: 0.7)),
              constraints: const BoxConstraints.tightFor(height: 40),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              border: kenar,
              enabledBorder: kenar,
              focusedBorder: kenar.copyWith(borderSide: const BorderSide(color: Renkler.lacivert, width: 1.5)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: 'Ekle',
          excludeSemantics: true,
          child: Tooltip(
            message: 'Ekle',
            child: SizedBox(
              width: 24,
              height: 24,
              child: OverflowBox(
                maxWidth: 44,
                maxHeight: 44,
                child: GestureDetector(
                  onTap: _ekle,
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(color: Renkler.lacivert, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// "Yeni liste oluştur" kartı; dokununca liste adı ve sekiz renkten biri seçilen forma dönüşür
class YeniListe extends StatefulWidget {
  final String ay;
  final bool acik;
  final ValueChanged<bool> acikDegisti;

  const YeniListe({super.key, required this.ay, required this.acik, required this.acikDegisti});

  @override
  State<YeniListe> createState() => _YeniListeState();
}

class _YeniListeState extends State<YeniListe> {
  final _ad = TextEditingController();
  final _odak = FocusNode();
  int _renk = 0;
  bool _gonderiliyor = false;

  @override
  void didUpdateWidget(YeniListe eski) {
    super.didUpdateWidget(eski);
    // Form her açılışta boş ve ilk renk seçili gelir
    if (widget.acik && !eski.acik) {
      _ad.clear();
      _renk = 0;
    }
  }

  @override
  void dispose() {
    _ad.dispose();
    _odak.dispose();
    super.dispose();
  }

  Future<void> _olustur() async {
    final ad = _ad.text.trim();
    if (ad.isEmpty) {
      _odak.requestFocus();
      return;
    }
    if (_gonderiliyor) return;

    final depo = context.read<ListeDeposu>();
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _gonderiliyor = true);
    try {
      await depo.listeOlustur(ay: widget.ay, ad: ad, renk: Renkler.listeRenkleri[_renk]);
      widget.acikDegisti(false);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.acik) {
      return Material(
        color: Renkler.arkaPlan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Renkler.kenarlik),
        ),
        child: InkWell(
          onTap: () => widget.acikDegisti(true),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Yeni liste oluştur',
                    style: Tema.baslik(boyut: 16, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: Renkler.acikGriZemin, shape: BoxShape.circle),
                  child: const Icon(Icons.add_rounded, size: 18, color: Renkler.koyuMetin),
                ),
              ],
            ),
          ),
        ),
      );
    }

    const kenar = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Renkler.girisKenarlik),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Renkler.kenarlik),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Liste Adı',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Renkler.griMetin),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ad,
            focusNode: _odak,
            autofocus: true,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(24)],
            onSubmitted: (_) => _olustur(),
            style: const TextStyle(fontSize: 15, color: Renkler.koyuMetin),
            decoration: InputDecoration(
              hintText: 'Örn. Gezilecek yerler',
              hintStyle: TextStyle(fontSize: 15, color: Renkler.griMetin.withValues(alpha: 0.7)),
              constraints: const BoxConstraints.tightFor(height: 44),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              border: kenar,
              enabledBorder: kenar,
              focusedBorder: kenar.copyWith(borderSide: const BorderSide(color: Renkler.lacivert, width: 1.5)),
            ),
          ),
          const SizedBox(height: 10),
          // Sekiz renk satırı baştan sona eşit aralıklarla doldurur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < Renkler.listeRenkleri.length; i++)
                _RenkHalkasi(
                  renk: Renkler.koddan(Renkler.listeRenkleri[i]),
                  sira: i + 1,
                  secili: _renk == i,
                  onTap: () => setState(() => _renk = i),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => widget.acikDegisti(false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: Renkler.koyuMetin,
                    side: const BorderSide(color: Renkler.girisKenarlik),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  child: const Text('Vazgeç'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _gonderiliyor ? null : _olustur,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: Renkler.lacivert,
                    disabledBackgroundColor: Renkler.lacivert.withValues(alpha: 0.7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  child: _gonderiliyor
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Oluştur'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Renk seçeneği: 20 px'lik renk dairesi; seçiliyken çevresinde aynı renkte halka
class _RenkHalkasi extends StatelessWidget {
  final Color renk;
  final int sira;
  final bool secili;
  final VoidCallback onTap;

  const _RenkHalkasi({required this.renk, required this.sira, required this.secili, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: secili,
      button: true,
      label: 'Renk $sira',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: secili ? renk : Colors.transparent, width: 2),
          ),
          alignment: Alignment.center,
          child: Container(width: 20, height: 20, decoration: BoxDecoration(color: renk, shape: BoxShape.circle)),
        ),
      ),
    );
  }
}
