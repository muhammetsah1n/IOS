import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../bilesenler/alt_sayfa.dart';
import '../bilesenler/basari_penceresi.dart';
import '../bilesenler/butonlar.dart';
import '../bilesenler/cizgi_ikon.dart';
import '../bilesenler/profil_basligi.dart';
import '../servisler/api_servisi.dart';
import '../servisler/oturum.dart';
import '../servisler/profil_servisi.dart';
import '../tema/renkler.dart';
import '../yardimcilar/kirpma.dart';

// Profil fotoğrafı 1:1 (yuvarlak görünür), kapak fotoğrafı 390:188 oranında kırpılır
enum FotoTuru {
  profil(
    baslik: 'Profil fotoğrafı',
    aciklama: 'Fotoğrafı sürükleyerek konumlandır, kaydırıcıyla yakınlaştır. Uygulamada yuvarlak (1:1) görünür.',
    basariMesaji: 'Profil fotoğrafın güncellendi.',
    oran: 1,
    ciktiGenisligi: 512,
  ),
  kapak(
    baslik: 'Kapak fotoğrafı',
    aciklama:
        'Fotoğrafı sürükleyerek konumlandır, kaydırıcıyla yakınlaştır. Uygulamada geniş şerit (390:188) olarak görünür.',
    basariMesaji: 'Kapak fotoğrafın güncellendi.',
    oran: ProfilBasligi.kapakOrani,
    ciktiGenisligi: 1170,
  );

  final String baslik;
  final String aciklama;
  final String basariMesaji;
  // genişlik / yükseklik
  final double oran;
  // Yüklenen PNG'nin genişliği (piksel)
  final int ciktiGenisligi;

  const FotoTuru({
    required this.baslik,
    required this.aciklama,
    required this.basariMesaji,
    required this.oran,
    required this.ciktiGenisligi,
  });
}

class FotoYuklemeEkrani extends StatefulWidget {
  final FotoTuru tur;

  const FotoYuklemeEkrani({super.key, required this.tur});

  @override
  State<FotoYuklemeEkrani> createState() => _FotoYuklemeEkraniState();
}

class _FotoYuklemeEkraniState extends State<FotoYuklemeEkrani> {
  static const _alanYuksekligi = 340.0;
  static const _enFazlaYakinlik = 3.0;

  // Seçilen fotoğraf; seçilmediyse null
  ui.Image? _foto;
  // Yakınlaştırma (1×–3×) ve fotoğrafın çerçeve ortasından kayması (ekran pikseli)
  double _yakinlik = 1;
  Offset _kayma = Offset.zero;
  // İki parmakla yakınlaştırma başladığındaki değerler
  double _baslangicYakinligi = 1;
  bool _yukleniyor = false;

  @override
  void dispose() {
    _foto?.dispose();
    super.dispose();
  }

  // Kırpma çerçevesinin boyutu: profilde 240 px'lik daire, kapakta kenarlardan 20 px içeride şerit
  Size _cerceve(double genislik) {
    if (widget.tur == FotoTuru.profil) {
      final cap = math.min(240.0, genislik - 40);
      return Size(cap, cap);
    }
    final w = genislik - 40;
    return Size(w, w / widget.tur.oran);
  }

  Size get _fotoBoyutu => Size(_foto!.width.toDouble(), _foto!.height.toDouble());

  // Fotoğrafın ekrandaki ölçeği: 1× yakınlıkta çerçeveyi tam dolduracak kadar büyütülür
  double _olcek(Size cerceve) => Kirpma.olcek(_fotoBoyutu, cerceve, _yakinlik);

  Offset _sinirla(Offset kayma, Size cerceve) => Kirpma.sinirla(kayma, _fotoBoyutu, cerceve, _yakinlik);

  Future<void> _fotoSec() async {
    final XFile? dosya;
    try {
      // Çok büyük fotoğraflar seçilirken küçültülür (kırpma için 2000 px yeterli)
      dosya = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, maxHeight: 2000);
    } on Exception {
      _mesajGoster('Galeri açılamadı.');
      return;
    }
    if (dosya == null) return;

    try {
      final kodcu = await ui.instantiateImageCodec(await dosya.readAsBytes());
      final kare = await kodcu.getNextFrame();
      if (!mounted) return;
      setState(() {
        _foto?.dispose();
        _foto = kare.image;
        _yakinlik = 1;
        _kayma = Offset.zero;
      });
    } on Exception {
      _mesajGoster('Bu dosya açılamadı. Başka bir fotoğraf seç.');
    }
  }

  // Çerçevenin içinde kalan kısmı keser ve PNG olarak döndürür
  Future<Uint8List> _kirp(Size cerceve) async {
    final foto = _foto!;
    final kaynak = Kirpma.kaynak(_fotoBoyutu, cerceve, _yakinlik, _kayma);

    final genislik = widget.tur.ciktiGenisligi;
    final yukseklik = (genislik / widget.tur.oran).round();
    final kayitci = ui.PictureRecorder();
    Canvas(kayitci).drawImageRect(
      foto,
      kaynak,
      Rect.fromLTWH(0, 0, genislik.toDouble(), yukseklik.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );
    final kirpilmis = await kayitci.endRecording().toImage(genislik, yukseklik);
    final veri = await kirpilmis.toByteData(format: ui.ImageByteFormat.png);
    kirpilmis.dispose();
    return veri!.buffer.asUint8List();
  }

  Future<void> _kirpVeYukle(Size cerceve) async {
    if (_foto == null) {
      _mesajGoster('Önce bir fotoğraf seç.');
      return;
    }
    final oturum = context.read<Oturum>();
    setState(() => _yukleniyor = true);
    try {
      final png = await _kirp(cerceve);
      final kullanici = await ProfilServisi.fotoYukle(oturum.token!, widget.tur.name, png);
      // Profildeki ve Gün sayfasındaki fotoğraf hemen değişir
      oturum.kullaniciyiGuncelle(kullanici);
      if (!mounted) return;
      setState(() => _yukleniyor = false);
      // "Tamamlandı" penceresi kapanınca Profil'e dönülür; yeni fotoğraf orada görünür
      await basariPenceresiGoster(context, widget.tur.basariMesaji);
      if (mounted) Navigator.of(context).pop();
    } on ApiHatasi catch (hata) {
      if (!mounted || oturumDustuyseCik(context, hata)) return;
      _mesajGoster(hata.mesaj);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _mesajGoster(String mesaj) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
  }

  @override
  Widget build(BuildContext context) {
    return AltSayfaIskeleti(
      baslik: widget.tur.baslik,
      geriEtiketi: 'Profil ayarlarına dön',
      child: LayoutBuilder(
        builder: (context, olcu) {
          final genislik = olcu.maxWidth;
          final cerceve = _cerceve(genislik);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
                child: Text(
                  widget.tur.aciklama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.45, color: Renkler.griMetin),
                ),
              ),
              const SizedBox(height: 16),
              _kirpmaAlani(genislik, cerceve),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
                child: Row(
                  children: [
                    const CizgiIkon(Ikonlar.uzaklas, boyut: 18, renk: Renkler.griMetin),
                    Expanded(
                      child: Slider(
                        value: _yakinlik,
                        min: 1,
                        max: _enFazlaYakinlik,
                        activeColor: Renkler.lacivert,
                        inactiveColor: Renkler.ilerlemeZemini,
                        semanticFormatterCallback: (deger) => 'Yakınlaştırma ${deger.toStringAsFixed(1)}×',
                        onChanged: _foto == null
                            ? null
                            : (deger) => setState(() {
                                _yakinlik = deger;
                                _kayma = _sinirla(_kayma, cerceve);
                              }),
                      ),
                    ),
                    const CizgiIkon(Ikonlar.yakinlas, boyut: 18, renk: Renkler.griMetin),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FotoSecButonu(onPressed: _yukleniyor ? null : _fotoSec),
                    const SizedBox(height: 10),
                    AnaButon(
                      yazi: 'Kırp ve yükle',
                      onPressed: () => _kirpVeYukle(cerceve),
                      yukleniyor: _yukleniyor,
                      yaziBoyutu: 17,
                      ikon: const CizgiIkon(Ikonlar.yukle, boyut: 20, renk: Colors.white, kalinlik: 2),
                    ),
                    const SizedBox(height: 12),
                    VazgecBaglantisi(onTap: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Koyu zemin, ortada beyaz çerçeve; çerçevenin dışı karartılır.
  // Fotoğraf tek parmakla sürüklenir, iki parmakla yakınlaştırılır.
  Widget _kirpmaAlani(double genislik, Size cerceve) {
    final foto = _foto;

    return Semantics(
      label: 'Kırpma alanı',
      child: GestureDetector(
        onScaleStart: (_) => _baslangicYakinligi = _yakinlik,
        onScaleUpdate: foto == null
            ? null
            : (ayrinti) => setState(() {
                _yakinlik = (_baslangicYakinligi * ayrinti.scale).clamp(1.0, _enFazlaYakinlik);
                _kayma = _sinirla(_kayma + ayrinti.focalPointDelta, cerceve);
              }),
        child: Container(
          height: _alanYuksekligi,
          color: Renkler.koyuMetin,
          child: ClipRect(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (foto != null)
                  // Fotoğraf, alanın ortasına göre kayma kadar ötelenir
                  Positioned(
                    left: genislik / 2 - foto.width * _olcek(cerceve) / 2 + _kayma.dx,
                    top: _alanYuksekligi / 2 - foto.height * _olcek(cerceve) / 2 + _kayma.dy,
                    width: foto.width * _olcek(cerceve),
                    height: foto.height * _olcek(cerceve),
                    child: RawImage(image: foto, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  )
                else
                  const Text(
                    'Henüz fotoğraf seçilmedi.',
                    style: TextStyle(fontSize: 14, color: Color(0xB3FFFFFF)),
                  ),
                // Çerçevenin dışını karartan katman
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _CerceveCizici(cerceve: cerceve, daire: widget.tur == FotoTuru.profil)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CerceveCizici extends CustomPainter {
  final Size cerceve;
  final bool daire;

  const _CerceveCizici({required this.cerceve, required this.daire});

  @override
  void paint(Canvas canvas, Size alan) {
    final dikdortgen = Rect.fromCenter(
      center: alan.center(Offset.zero),
      width: cerceve.width,
      height: cerceve.height,
    );
    final cerceveYolu = Path();
    if (daire) {
      cerceveYolu.addOval(dikdortgen);
    } else {
      cerceveYolu.addRRect(RRect.fromRectAndRadius(dikdortgen, const Radius.circular(12)));
    }

    // Alanın tamamından çerçeve çıkarılır, kalan kısım yarı saydam koyu boyanır
    final karartma = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & alan), cerceveYolu);
    canvas.drawPath(karartma, Paint()..color = const Color(0x8C0E1424));
    canvas.drawPath(
      cerceveYolu,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CerceveCizici eski) => eski.cerceve != cerceve || eski.daire != daire;
}

// Lacivert çerçeveli beyaz "Fotoğraf seç" butonu
class _FotoSecButonu extends StatelessWidget {
  final VoidCallback? onPressed;

  const _FotoSecButonu({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Renkler.lacivert,
          backgroundColor: Colors.white,
          side: const BorderSide(color: Renkler.lacivert, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CizgiIkon(Ikonlar.fotograf, boyut: 20, renk: Renkler.lacivert),
            SizedBox(width: 8),
            Text('Fotoğraf seç'),
          ],
        ),
      ),
    );
  }
}
