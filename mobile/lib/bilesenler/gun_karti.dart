import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../servisler/gorev_deposu.dart';
import '../servisler/not_deposu.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'gun_plani.dart';
import 'gunluk_not.dart';
import 'yapilacaklar.dart';

// Tek bir günün kartı: üstte gün numarası, gün adı ve ay; altında sırasıyla
// "Gün planı", "Yapılacaklar" (haftalık yapılacaklar dahil), "Alışkanlıklar" ve "Günlük not".
// Kartın içi kaydırılır; üstte ve altta içe doğru sönen (fade) bir maske vardır.
class GunKarti extends StatefulWidget {
  final DateTime gun;

  const GunKarti({super.key, required this.gun});

  // Günler PageView'da sayfa sayfa dizilir. Ortadaki sayfa uygulamanın açıldığı gündür;
  // böylece hem geçmiş hem gelecek günlere kaydırılabilir.
  static const ortaSayfa = 10000;

  static int sayfaNo(DateTime bugun, DateTime gun) => ortaSayfa + Tarih.gunFarki(gun, bugun);
  static DateTime sayfaninGunu(DateTime bugun, int sayfa) => Tarih.gunEkle(bugun, sayfa - ortaSayfa);

  @override
  State<GunKarti> createState() => _GunKartiState();
}

class _GunKartiState extends State<GunKarti> {
  @override
  void initState() {
    super.initState();
    // Sayfa ekrana gelince o günün planları, yapılacakları ve notu istenir (çizim bittikten sonra)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _yukle();
    });
  }

  void _yukle() {
    context.read<PlanDeposu>().yukle(widget.gun);
    context.read<GorevDeposu>().yukle(widget.gun);
    context.read<NotDeposu>().yukle(widget.gun);
  }

  @override
  void didUpdateWidget(GunKarti eski) {
    super.didUpdateWidget(eski);
    // Aynı kart başka bir güne geçerse o günün verisi istenir
    if (Tarih.gunFarki(widget.gun, eski.gun) != 0) _yukle();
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
      child: RefreshIndicator(
        color: Renkler.lacivert,
        // Aşağı çekince planlar, yapılacaklar ve not yeniden yüklenir
        onRefresh: () => Future.wait([
          context.read<PlanDeposu>().yukle(widget.gun, yenile: true),
          context.read<GorevDeposu>().yukle(widget.gun, yenile: true),
          context.read<NotDeposu>().yukle(widget.gun, yenile: true),
        ]),
        child: SonenKaydirma(
          // Alttaki boşluk yanlardaki kadar (22 px)
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          children: [
            _GunBasligi(gun: widget.gun),
            const SizedBox(height: 16),
            GunPlani(gun: widget.gun),
            const SizedBox(height: 16),
            Yapilacaklar(gun: widget.gun),
            const SizedBox(height: 16),
            const _Aliskanliklar(),
            const SizedBox(height: 16),
            GunlukNot(gun: widget.gun),
          ],
        ),
      ),
    );
  }
}

// Üstte ve altta içe doğru sönen (fade) kaydırılabilir liste.
// Üst fade, kaydırma en üstteyken yoktur (tarih açıkta kalsın); alt fade en sondayken kalkar.
// İlk açılışta alt fade 900 ms'de yumuşakça gelir.
class SonenKaydirma extends StatefulWidget {
  final EdgeInsets padding;
  final List<Widget> children;

  const SonenKaydirma({super.key, required this.padding, required this.children});

  @override
  State<SonenKaydirma> createState() => _SonenKaydirmaState();
}

class _SonenKaydirmaState extends State<SonenKaydirma> {
  static const _ustYukseklik = 44.0;
  static const _altYukseklik = 46.0;

  bool _ustte = true;
  bool _sonda = false;
  // İlk açılış animasyonu bitince alt fade değişimleri daha kısa sürer
  bool _ilkAcilis = true;

  bool _konumDegisti(ScrollMetrics olcu) {
    final ustte = olcu.pixels <= olcu.minScrollExtent + 0.5;
    final sonda = olcu.pixels >= olcu.maxScrollExtent - 0.5;
    if (ustte != _ustte || sonda != _sonda) {
      setState(() {
        _ustte = ustte;
        _sonda = sonda;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (b) => b.depth == 0 && _konumDegisti(b.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (b) => b.depth == 0 && _konumDegisti(b.metrics),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: _ustte ? 0 : _ustYukseklik),
          duration: const Duration(milliseconds: 360),
          curve: Curves.ease,
          builder: (context, ust, cocuk) => TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _sonda ? 0 : _altYukseklik),
            duration: Duration(milliseconds: _ilkAcilis ? 900 : 360),
            curve: Curves.easeOut,
            onEnd: () => _ilkAcilis = false,
            builder: (context, alt, cocuk) => ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (alan) {
                final h = alan.height <= 0 ? 1.0 : alan.height;
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                  stops: [0, (ust / h).clamp(0.0, 0.5), (1 - alt / h).clamp(0.5, 1.0), 1],
                ).createShader(alan);
              },
              child: cocuk,
            ),
            child: cocuk,
          ),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: widget.padding,
            children: widget.children,
          ),
        ),
      ),
    );
  }
}

// "Alışkanlıklar" bölümü her gün görünür; bu bölümde kalem (düzenleme) yoktur,
// alışkanlıklar Alışkanlıklar sayfasında düzenlenir. Alışkanlık verisi 8. haftada eklenecek.
class _Aliskanliklar extends StatelessWidget {
  const _Aliskanliklar();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 36,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Alışkanlıklar',
              style: Tema.baslik(boyut: 18, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: Renkler.arkaPlan,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Renkler.kenarlik),
            boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
          ),
          child: const Row(
            children: [
              Icon(Icons.autorenew_rounded, size: 22, color: Renkler.griMetin),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Alışkanlık takibi 8. haftada eklenecek.',
                  style: TextStyle(fontSize: 14, color: Renkler.griMetin),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Kartın üstü: solda büyük gün numarası, sağda gün adı ve ay
class _GunBasligi extends StatelessWidget {
  final DateTime gun;

  const _GunBasligi({required this.gun});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Renkler.koyuMetin, width: 2))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('${gun.day}', style: Tema.baslik(boyut: 40).copyWith(height: 0.85, letterSpacing: -1.6)),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Tarih.gunAdi(gun),
                  style: Tema.baslik(boyut: 17).copyWith(height: 1.1, color: Renkler.koyuMetin),
                ),
                const SizedBox(height: 2),
                Text(Tarih.ayYil(gun), style: const TextStyle(fontSize: 13, color: Renkler.griMetin)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
