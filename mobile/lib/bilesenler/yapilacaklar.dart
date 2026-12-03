import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../modeller/gorev.dart';
import '../servisler/api_servisi.dart';
import '../servisler/gorev_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'gun_plani.dart' show BilgiMesaji;
import 'kesikli_cerceve.dart';

// Gün kartındaki "Yapılacaklar" bölümü: gruplar (ilerleme çubuklu), grupsuz görevler ve
// o haftanın "Haftalık yapılacaklar"ı.
// Kalem butonuyla düzenleme moduna geçilir: kutuların çerçevesi noktalı açık mavi olur,
// onay kutularının yerine çöp kutusu gelir, yazılar yerinde düzenlenir.
class Yapilacaklar extends StatelessWidget {
  final DateTime gun;

  const Yapilacaklar({super.key, required this.gun});

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<GorevDeposu>();
    final duzenleniyor = depo.duzenlemeModu;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Yapılacaklar',
                  style: Tema.baslik(boyut: 18, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
                ),
              ),
              if (duzenleniyor)
                FilledButton(
                  onPressed: () {
                    // Açık yazı alanı kapanırken değişiklik kaydedilir
                    FocusScope.of(context).unfocus();
                    depo.duzenlemeModu = false;
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Renkler.lacivert,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Bitti'),
                )
              else
                IconButton(
                  onPressed: () => depo.duzenlemeModu = true,
                  tooltip: 'Yapılacakları düzenle',
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Renkler.koyuMetin),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ..._icerik(context, depo, duzenleniyor),
      ],
    );
  }

  List<Widget> _icerik(BuildContext context, GorevDeposu depo, bool duzenleniyor) {
    final gruplar = depo.gunGruplari(gun);
    final hata = depo.hata(gun);

    if (hata != null) {
      return [
        BilgiMesaji(
          ikon: Icons.cloud_off_rounded,
          mesaj: hata,
          buton: TextButton(onPressed: () => depo.yukle(gun, yenile: true), child: const Text('Tekrar dene')),
        ),
      ];
    }

    if (gruplar == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
        ),
      ];
    }

    final haftalik = depo.haftalikGrup(gun);
    final haftalikGoster = duzenleniyor || (haftalik != null && haftalik.gorevler.isNotEmpty);
    final gorunenler = [for (final g in gruplar) if (!g.grupsuz || g.gorevler.isNotEmpty) g];

    if (!duzenleniyor && gorunenler.isEmpty && !haftalikGoster) {
      final bugunMu = Tarih.gunFarki(gun, DateTime.now()) == 0;
      return [
        BilgiMesaji(
          ikon: Icons.checklist_rounded,
          mesaj: bugunMu ? 'Bugün için yapılacak yok.' : 'Bu gün için yapılacak yok.',
        ),
      ];
    }

    return [
      for (final grup in gorunenler)
        _GrupKutusu(key: ValueKey('grup-${grup.id}'), gun: gun, grup: grup, duzenleniyor: duzenleniyor),
      if (haftalikGoster)
        _GrupKutusu(
          key: const ValueKey('haftalik'),
          gun: gun,
          grup: haftalik,
          haftalik: true,
          duzenleniyor: duzenleniyor,
        ),
      if (duzenleniyor)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: _EkleButonu(
                  yazi: 'Grup ekle',
                  dolu: true,
                  onTap: () => _hataGoster(context, () => depo.grupEkle(gun, 'Yeni grup', duzenlemede: true)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EkleButonu(
                  yazi: 'Görev ekle',
                  dolu: true,
                  onTap: () => _hataGoster(
                    context,
                    () => depo.gorevEkle(metin: 'Yeni görev', gun: gun, duzenlemede: true),
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

// API hatasını alttaki bildirimle gösterir
Future<void> _hataGoster(BuildContext context, Future<Object?> Function() islem) async {
  final mesajlar = ScaffoldMessenger.of(context);
  try {
    await islem();
  } on ApiHatasi catch (hata) {
    mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
  }
}

// Bir grup: başlık, "tamamlanan / toplam", ilerleme çubuğu ve görevler.
// Grupsuz görevler başlıksız ve zeminsiz gösterilir.
// Haftalık yapılacaklar henüz hiç görev eklenmediyse grup null gelir (yalnızca düzenleme modunda görünür).
class _GrupKutusu extends StatelessWidget {
  final DateTime gun;
  final GorevGrubu? grup;
  final bool haftalik;
  final bool duzenleniyor;

  const _GrupKutusu({super.key, required this.gun, required this.grup, required this.duzenleniyor, this.haftalik = false});

  @override
  Widget build(BuildContext context) {
    final depo = context.read<GorevDeposu>();
    final grup = this.grup;
    final gorevler = grup?.gorevler ?? const <Gorev>[];
    final grupsuz = grup?.grupsuz ?? false;

    final satirlar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final gorev in gorevler)
          duzenleniyor
              ? _GorevDuzenlemeSatiri(
                  key: ValueKey('gorev-${gorev.id}'),
                  gorev: gorev,
                  odaklan: depo.yeniEklenenId == gorev.id,
                )
              : _GorevSatiri(key: ValueKey('gorev-${gorev.id}'), gorev: gorev),
        if (duzenleniyor && !grupsuz)
          _EkleButonu(
            yazi: 'Görev ekle',
            onTap: () => _hataGoster(
              context,
              () => depo.gorevEkle(
                metin: 'Yeni görev',
                gun: gun,
                grupId: haftalik ? null : grup!.id,
                haftalik: haftalik,
                duzenlemede: true,
              ),
            ),
          ),
      ],
    );

    if (grupsuz) {
      return Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: satirlar);
    }

    final yapilan = grup?.tamamlananSayisi ?? 0;
    const sayacStili = TextStyle(fontSize: 13, color: Renkler.griMetin);
    final baslikStili = Tema.baslik(boyut: 16, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin, height: 1.25);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KesikliCerceve(
        acik: duzenleniyor,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          decoration: BoxDecoration(
            color: haftalik ? Renkler.haftalikZemin : Renkler.acikGriZemin,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    // Düzenlemede başlığın soluna çöp kutusu gelir (haftalıkta grup henüz yoksa silinecek bir şey yok)
                    if (duzenleniyor && grup != null) ...[
                      _CopKutusu(
                        aciklama: haftalik ? 'Haftalık yapılacakları sil' : 'Grubu sil',
                        onTap: () => _hataGoster(context, () => depo.grupSil(grup)),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: duzenleniyor && !haftalik
                          ? SatirIciYazi(
                              key: ValueKey('grup-adi-${grup!.id}'),
                              metin: grup.ad ?? '',
                              stil: baslikStili,
                              etiket: 'Grup adı',
                              enFazla: 100,
                              bosMesaji: 'Grup adı boş olamaz.',
                              odaklan: depo.yeniEklenenId == grup.id,
                              kaydet: (ad) => depo.grupAdiniDegistir(grup, ad),
                            )
                          : Text(
                              haftalik ? 'Haftalık yapılacaklar' : grup!.ad ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: baslikStili,
                            ),
                    ),
                    const SizedBox(width: 8),
                    Text('$yapilan / ${gorevler.length}', style: sayacStili),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _IlerlemeCubugu(oran: grup?.ilerleme ?? 0),
              const SizedBox(height: 8),
              satirlar,
            ],
          ),
        ),
      ),
    );
  }
}

class _IlerlemeCubugu extends StatelessWidget {
  final double oran;

  const _IlerlemeCubugu({required this.oran});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'İlerleme yüzde ${(oran * 100).round()}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Container(
          height: 4,
          color: Renkler.ilerlemeZemini,
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 240),
            widthFactor: oran,
            child: Container(
              decoration: BoxDecoration(color: Renkler.lacivert, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ),
      ),
    );
  }
}

// Normal görünümde görev: onay kutusu ve metin; satırın tamamına dokununca işaretlenir
class _GorevSatiri extends StatelessWidget {
  final Gorev gorev;

  const _GorevSatiri({super.key, required this.gorev});

  @override
  Widget build(BuildContext context) {
    final yapildi = gorev.tamamlandi;

    return Semantics(
      container: true,
      label: '${gorev.metin} tamamlandı',
      checked: yapildi,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _hataGoster(
          context,
          () => context.read<GorevDeposu>().gorevGuncelle(gorev.copyWith(tamamlandi: !yapildi)),
        ),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              SizedBox(width: 22, height: 22, child: _OnayKutusu(secili: yapildi)),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(gorev.metin, style: _gorevStili(yapildi)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Düzenleme modunda görev: onay kutusunun yerinde çöp kutusu, metin yerinde düzenlenir.
// Satırın yüksekliği ve yazının yeri normal görünümle aynıdır.
class _GorevDuzenlemeSatiri extends StatelessWidget {
  final Gorev gorev;
  final bool odaklan;

  const _GorevDuzenlemeSatiri({super.key, required this.gorev, required this.odaklan});

  @override
  Widget build(BuildContext context) {
    final depo = context.read<GorevDeposu>();

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          _CopKutusu(aciklama: 'Görevi sil', onTap: () => _hataGoster(context, () => depo.gorevSil(gorev))),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SatirIciYazi(
                metin: gorev.metin,
                stil: _gorevStili(gorev.tamamlandi).copyWith(decoration: TextDecoration.none),
                etiket: 'Görev',
                enFazla: 200,
                bosMesaji: 'Görev boş olamaz.',
                odaklan: odaklan,
                kaydet: (metin) => depo.gorevGuncelle(gorev.copyWith(metin: metin)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _gorevStili(bool yapildi) => TextStyle(
  fontSize: 15,
  height: 1.3,
  color: yapildi ? Renkler.griMetin : Renkler.koyuMetin,
  decoration: yapildi ? TextDecoration.lineThrough : null,
  decorationColor: Renkler.griMetin,
);

class _OnayKutusu extends StatelessWidget {
  final bool secili;

  const _OnayKutusu({required this.secili});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: secili ? Renkler.lacivert : Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Renkler.lacivert, width: 2),
      ),
      child: secili ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
    );
  }
}

// Onay kutusuyla aynı yerde duran 22 px'lik çöp kutusu (simge kutunun %80'i).
// Dokunma alanı görünmez şekilde 44 px'e genişletilir; yerleşim değişmez.
class _CopKutusu extends StatelessWidget {
  final String aciklama;
  final VoidCallback onTap;

  const _CopKutusu({required this.aciklama, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: aciklama,
      excludeSemantics: true,
      child: Tooltip(
        message: aciklama,
        child: SizedBox(
          width: 22,
          height: 22,
          child: OverflowBox(
            maxWidth: 44,
            maxHeight: 44,
            child: InkResponse(
              onTap: onTap,
              radius: 20,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.delete_outline_rounded, size: 17.6, color: Renkler.hata),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EkleButonu extends StatelessWidget {
  final String yazi;
  final VoidCallback onTap;
  // true: gri zeminli, ortalı (bölümün altındaki butonlar); false: grubun içinde, sola yaslı
  final bool dolu;

  const _EkleButonu({required this.yazi, required this.onTap, this.dolu = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dolu ? Renkler.acikGriZemin : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: dolu ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              const Icon(Icons.add_rounded, size: 18, color: Renkler.lacivert),
              const SizedBox(width: 8),
              // Dar ekranlarda iki düğme yan yana sığmazsa yazı kısaltılır, taşmaz
              Flexible(
                child: Text(
                  yazi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Renkler.lacivert),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Kenarlıksız, zeminsiz yazı alanı: normal metinle aynı yerde ve aynı boyutta durur.
// Alandan çıkınca, klavyede "Bitti"ye basınca ya da alan kapanırken (düzenleme bitince) kaydedilir.
// Boş bırakılırsa eski metin geri yazılır.
class SatirIciYazi extends StatefulWidget {
  final String metin;
  final TextStyle stil;
  final String etiket;
  final int enFazla;
  final String bosMesaji;
  // Yeni eklenen satırda alan açılır açılmaz yazılabilsin diye
  final bool odaklan;
  final Future<void> Function(String) kaydet;

  const SatirIciYazi({
    super.key,
    required this.metin,
    required this.stil,
    required this.etiket,
    required this.enFazla,
    required this.bosMesaji,
    required this.kaydet,
    this.odaklan = false,
  });

  @override
  State<SatirIciYazi> createState() => _SatirIciYaziState();
}

class _SatirIciYaziState extends State<SatirIciYazi> {
  late final TextEditingController _denetleyici = TextEditingController(text: widget.metin);
  final FocusNode _odak = FocusNode();
  // Kapanırken context kullanılamadığı için baştan alınır
  late ScaffoldMessengerState _mesajlar;
  String? _sonGonderilen;

  @override
  void initState() {
    super.initState();
    _odak.addListener(() {
      if (!_odak.hasFocus) _kaydet();
    });
    if (widget.odaklan) {
      // "Yeni görev" yazısı seçili gelir; yazmaya başlayınca yerine geçer
      _denetleyici.selection = TextSelection(baseOffset: 0, extentOffset: widget.metin.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _odak.requestFocus();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mesajlar = ScaffoldMessenger.of(context);
  }

  @override
  void didUpdateWidget(SatirIciYazi eski) {
    super.didUpdateWidget(eski);
    // Kaydedilen metin sunucudan dönünce (ya da hata olup eski haline dönünce) alanı günceller
    if (widget.metin != eski.metin && !_odak.hasFocus) _denetleyici.text = widget.metin;
  }

  @override
  void dispose() {
    final yeni = _denetleyici.text.trim();
    if (yeni.isNotEmpty && yeni != widget.metin && yeni != _sonGonderilen) {
      final kaydet = widget.kaydet;
      final mesajlar = _mesajlar;
      WidgetsBinding.instance.addPostFrameCallback((_) => _gonder(kaydet, mesajlar, yeni));
    }
    _denetleyici.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _kaydet() {
    final yeni = _denetleyici.text.trim();
    if (yeni.isEmpty) {
      _denetleyici.text = widget.metin;
      _mesajlar.showSnackBar(SnackBar(content: Text(widget.bosMesaji)));
      return;
    }
    if (yeni == widget.metin || yeni == _sonGonderilen) return;
    _sonGonderilen = yeni;
    _gonder(widget.kaydet, _mesajlar, yeni);
  }

  static Future<void> _gonder(
    Future<void> Function(String) kaydet,
    ScaffoldMessengerState mesajlar,
    String metin,
  ) async {
    try {
      await kaydet(metin);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _denetleyici,
      focusNode: _odak,
      style: widget.stil,
      textInputAction: TextInputAction.done,
      inputFormatters: [LengthLimitingTextInputFormatter(widget.enFazla)],
      onSubmitted: (_) => _odak.unfocus(),
      decoration: Tema.sadeAlan(ipucu: widget.etiket, ipucuStili: widget.stil.copyWith(color: Renkler.griMetin)),
    );
  }
}
