import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../bilesenler/ay_takvimi.dart';
import '../bilesenler/durum_mesajlari.dart';
import '../bilesenler/liste_karti.dart';
import '../modeller/liste.dart';
import '../servisler/liste_deposu.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';

// Ay sekmesi: üstte yıl ve ay adı, altında aylık takvim, ayın listeleri ve "Yeni liste oluştur".
// Aylar arasında sağa-sola kaydırılarak (PageView) geçilir.
class AySayfasi extends StatefulWidget {
  // Takvimde bir güne dokununca o günü Gün sekmesinde açmak için
  final ValueChanged<DateTime> gunAc;

  const AySayfasi({super.key, required this.gunAc});

  // Aylar PageView'da sayfa sayfa dizilir; ortadaki sayfa uygulamanın açıldığı aydır
  static const ortaSayfa = 1200;

  static int sayfaNo(DateTime bugun, DateTime ay) => ortaSayfa + Tarih.ayFarki(ay, bugun);
  static DateTime sayfaninAyi(DateTime bugun, int sayfa) => DateTime(bugun.year, bugun.month + sayfa - ortaSayfa);

  @override
  State<AySayfasi> createState() => _AySayfasiState();
}

class _AySayfasiState extends State<AySayfasi> {
  late final PlanDeposu _planlar = context.read<PlanDeposu>();
  // Açılınca Gün sekmesinde görünen günün ayı gösterilir
  late final PageController _sayfalar = PageController(
    initialPage: AySayfasi.sayfaNo(_planlar.bugun, _planlar.seciliGun),
  );

  @override
  void dispose() {
    _sayfalar.dispose();
    super.dispose();
  }

  void _sayfaDegisti(int sayfa) {
    // Komşu aylar önceden yüklenir; kaydırınca planlar ve listeler beklemeden görünür
    final listeler = context.read<ListeDeposu>();
    for (final komsu in [sayfa - 1, sayfa + 1]) {
      final ay = AySayfasi.sayfaninAyi(_planlar.bugun, komsu);
      _planlar.ayYukle(ay);
      listeler.yukle(Tarih.ayAnahtari(ay));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Aylar arasında 16 px boşluk: PageView 12, her sayfa 8 px içeriden başlar (12 + 8 = 20)
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
      child: PageView.builder(
        controller: _sayfalar,
        onPageChanged: _sayfaDegisti,
        itemBuilder: (context, sayfa) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: _AyIcerigi(ay: AySayfasi.sayfaninAyi(_planlar.bugun, sayfa), gunAc: widget.gunAc),
        ),
      ),
    );
  }
}

// Tek bir ayın sayfası
class _AyIcerigi extends StatefulWidget {
  final DateTime ay;
  final ValueChanged<DateTime> gunAc;

  const _AyIcerigi({required this.ay, required this.gunAc});

  @override
  State<_AyIcerigi> createState() => _AyIcerigiState();
}

class _AyIcerigiState extends State<_AyIcerigi> {
  // Düzenlenen listenin numarası; aynı anda tek liste düzenlenir
  int? _duzenlenenListe;
  bool _yeniListeAcik = false;
  // Liste kartlarının ölçülen yükseklikleri (kartları sütunlara dağıtmak için)
  final Map<int, double> _yukseklikler = {};

  // Kart henüz ölçülmediyse yüksekliği öğe sayısına göre tahmin edilir (başlık + her öğe 44 px)
  static double _tahminiYukseklik(Liste liste) => 62 + (liste.ogeler.isEmpty ? 52 : liste.ogeler.length * 44);

  String get _ayAnahtari => Tarih.ayAnahtari(widget.ay);

  @override
  void initState() {
    super.initState();
    // Sayfa ekrana gelince ayın planları ve listeleri istenir (çizim bittikten sonra)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PlanDeposu>().ayYukle(widget.ay);
      context.read<ListeDeposu>().yukle(_ayAnahtari);
    });
  }

  void _duzenlemeDegisti(Liste liste) {
    setState(() {
      _duzenlenenListe = _duzenlenenListe == liste.id ? null : liste.id;
      _yeniListeAcik = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final listeDeposu = context.watch<ListeDeposu>();

    return RefreshIndicator(
      color: Renkler.lacivert,
      // Aşağı çekince ayın planları ve listeleri yeniden yüklenir
      onRefresh: () => Future.wait([
        context.read<PlanDeposu>().ayYukle(widget.ay, yenile: true),
        listeDeposu.yukle(_ayAnahtari, yenile: true),
      ]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          _AyBasligi(ay: widget.ay),
          const SizedBox(height: 16),
          AyTakvimi(ay: widget.ay, gunSecildi: widget.gunAc),
          const SizedBox(height: 16),
          ..._listeler(listeDeposu),
        ],
      ),
    );
  }

  List<Widget> _listeler(ListeDeposu depo) {
    final listeler = depo.listeler(_ayAnahtari);
    final hata = depo.hata(_ayAnahtari);

    if (hata != null) {
      return [
        HataMesaji(mesaj: hata, tekrarDene: () => depo.yukle(_ayAnahtari, yenile: true)),
      ];
    }

    if (listeler == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
        ),
      ];
    }

    // Kartlar iki sütuna, sırayla o an daha kısa olan sütunun altına yerleştirilir;
    // böylece her kart bir üstündekinin hemen altında durur, aralarda boşluk kalmaz
    const aralik = 12.0;
    final sutunlar = [<Liste>[], <Liste>[]];
    final sutunYuksekligi = [0.0, 0.0];
    for (final liste in listeler) {
      final sira = sutunYuksekligi[1] < sutunYuksekligi[0] ? 1 : 0;
      sutunlar[sira].add(liste);
      sutunYuksekligi[sira] += (_yukseklikler[liste.id] ?? _tahminiYukseklik(liste)) + aralik;
    }

    Widget sutun(List<Liste> kartlar) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final liste in kartlar)
          Padding(
            // Kalıcı anahtar: kart sütun değiştirince içindeki yazı alanı (ve klavye) kapanmaz
            key: GlobalObjectKey('liste-${liste.id}'),
            padding: const EdgeInsets.only(bottom: aralik),
            child: _YukseklikBildiren(
              degisti: (yukseklik) {
                if (!mounted || ((_yukseklikler[liste.id] ?? -1) - yukseklik).abs() < 0.5) return;
                setState(() => _yukseklikler[liste.id] = yukseklik);
              },
              child: ListeKarti(
                liste: liste,
                duzenleniyor: _duzenlenenListe == liste.id,
                duzenlemeDegisti: () => _duzenlemeDegisti(liste),
              ),
            ),
          ),
      ],
    );

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: sutun(sutunlar[0])),
          const SizedBox(width: aralik),
          Expanded(child: sutun(sutunlar[1])),
        ],
      ),
      const SizedBox(height: 4),
      YeniListe(
        ay: _ayAnahtari,
        acik: _yeniListeAcik,
        acikDegisti: (acik) => setState(() {
          _yeniListeAcik = acik;
          if (acik) _duzenlenenListe = null;
        }),
      ),
    ];
  }
}

// Çocuğunun yüksekliği değişince (çizim bittikten sonra) bildirir
class _YukseklikBildiren extends SingleChildRenderObjectWidget {
  final ValueChanged<double> degisti;

  const _YukseklikBildiren({required this.degisti, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderYukseklikBildiren(degisti);

  @override
  void updateRenderObject(BuildContext context, _RenderYukseklikBildiren renderObject) {
    renderObject.degisti = degisti;
  }
}

class _RenderYukseklikBildiren extends RenderProxyBox {
  ValueChanged<double> degisti;
  double? _son;

  _RenderYukseklikBildiren(this.degisti);

  @override
  void performLayout() {
    super.performLayout();
    final yukseklik = size.height;
    if (yukseklik == _son) return;
    _son = yukseklik;
    // Çizim sırasında setState yapılamaz; kare bitince bildirilir
    WidgetsBinding.instance.addPostFrameCallback((_) => degisti(yukseklik));
  }
}

// Üstte küçük yıl, altında büyük ay adı
class _AyBasligi extends StatelessWidget {
  final DateTime ay;

  const _AyBasligi({required this.ay});

  @override
  Widget build(BuildContext context) {
    // Yükseklik en az 60; büyük yazı boyutunda başlık sığsın diye uzayabilir
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ay.year}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Renkler.griMetin),
          ),
          const SizedBox(height: 2),
          Text(
            Tarih.ayAdi(ay),
            style: Tema.baslik(boyut: 32).copyWith(height: 1.1, letterSpacing: -0.64, color: Renkler.koyuMetin),
          ),
        ],
      ),
    );
  }
}
