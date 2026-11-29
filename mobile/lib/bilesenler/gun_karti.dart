import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../servisler/gorev_deposu.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'gun_plani.dart';
import 'yapilacaklar.dart';

// Tek bir günün sayfası: üstte gün numarası, gün adı ve ay; altında "Gün planı" ve "Yapılacaklar".
// Ana sayfada kenarlıklı kart olarak, günlük sayfada tam ekran gösterilir.
class GunKarti extends StatefulWidget {
  final DateTime gun;
  final bool tamEkran;

  const GunKarti({super.key, required this.gun, this.tamEkran = false});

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
    // Sayfa ekrana gelince o günün planları ve yapılacakları istenir (çizim bittikten sonra)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PlanDeposu>().yukle(widget.gun);
      context.read<GorevDeposu>().yukle(widget.gun);
    });
  }

  @override
  void didUpdateWidget(GunKarti eski) {
    super.didUpdateWidget(eski);
    // Aynı kart başka bir güne geçerse o günün verisi istenir
    if (Tarih.gunFarki(widget.gun, eski.gun) != 0) {
      context.read<PlanDeposu>().yukle(widget.gun);
      context.read<GorevDeposu>().yukle(widget.gun);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tamEkran = widget.tamEkran;

    final icerik = RefreshIndicator(
      color: Renkler.lacivert,
      // Aşağı çekince planlar ve yapılacaklar yeniden yüklenir
      onRefresh: () => Future.wait([
        context.read<PlanDeposu>().yukle(widget.gun, yenile: true),
        context.read<GorevDeposu>().yukle(widget.gun, yenile: true),
      ]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: tamEkran ? const EdgeInsets.fromLTRB(22, 28, 14, 20) : const EdgeInsets.fromLTRB(22, 18, 14, 14),
        children: [
          // Tam ekranda sağ üstteki buton başlığın üstüne binmesin diye sağda boşluk bırakılır
          _GunBasligi(gun: widget.gun, buyuk: tamEkran, sagBosluk: tamEkran ? 52 : 0),
          const SizedBox(height: 16),
          GunPlani(gun: widget.gun),
          const SizedBox(height: 16),
          Yapilacaklar(gun: widget.gun),
        ],
      ),
    );

    if (tamEkran) return icerik;

    return Container(
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Renkler.kenarlik),
        boxShadow: const [BoxShadow(color: Color(0x120E1424), blurRadius: 30, offset: Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: icerik,
    );
  }
}

// Kartın üstü: solda büyük gün numarası, sağda gün adı ve ay
class _GunBasligi extends StatelessWidget {
  final DateTime gun;
  final bool buyuk;
  final double sagBosluk;

  const _GunBasligi({required this.gun, required this.buyuk, required this.sagBosluk});

  @override
  Widget build(BuildContext context) {
    final numaraBoyutu = buyuk ? 48.0 : 40.0;

    return Container(
      padding: EdgeInsets.only(bottom: 12, right: sagBosluk),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Renkler.koyuMetin, width: 2))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${gun.day}',
            style: Tema.baslik(boyut: numaraBoyutu).copyWith(height: 0.85, letterSpacing: -0.04 * numaraBoyutu),
          ),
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
