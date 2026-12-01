import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modeller/plan.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../yardimcilar/tarih.dart';

// Aylık takvim kartı: haftanın günleri ve 7 sütunlu ay ızgarası (GridView).
// Her günde o günün planları küçük renkli çubuklar olarak görünür; güne dokununca o gün açılır.
class AyTakvimi extends StatelessWidget {
  // Bir günde en fazla bu kadar çubuk gösterilir; fazlası "+n" çubuğunda toplanır
  static const _enFazlaCubuk = 3;

  final DateTime ay;
  final ValueChanged<DateTime> gunSecildi;

  const AyTakvimi({super.key, required this.ay, required this.gunSecildi});

  // Izgaranın günleri: ayın ilk gününün haftasının pazartesisinden başlar,
  // son gününün haftasının pazarında biter (5 ya da 6 hafta)
  static List<DateTime> izgaraGunleri(DateTime ay) {
    final ilk = DateTime(ay.year, ay.month, 1);
    final son = DateTime(ay.year, ay.month, Tarih.aydakiGunSayisi(ay));
    final baslangic = Tarih.haftaBasi(ilk);
    final gunSayisi = Tarih.gunFarki(son, baslangic) + 1 + (7 - son.weekday);
    return [for (var i = 0; i < gunSayisi; i++) Tarih.gunEkle(baslangic, i)];
  }

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<PlanDeposu>();
    final gunler = izgaraGunleri(ay);
    final hata = depo.ayHatasi(ay);
    final bugun = DateTime.now();

    // Ayın en kalabalık gününe göre satır yüksekliği; tüm satırlar aynı yükseklikte olur
    var cubukSayisi = 0;
    for (final gun in gunler) {
      cubukSayisi = math.max(cubukSayisi, math.min(_enFazlaCubuk, depo.planlar(gun)?.length ?? 0));
    }
    // Üç çubuk varsa çubuklar ve yazıları küçülür
    final sik = cubukSayisi > 2;
    final cubukYuksekligi = sik ? 15.0 : 20.0;
    // Hücre: 2 px dış boşluk + 6 üst + 26 rakam + (6 + çubuklar) + 4 alt + 2 px dış boşluk
    final cubuklar = cubukSayisi > 0 ? 6 + cubukSayisi * cubukYuksekligi + (cubukSayisi - 1) * 3.0 : 0.0;
    final hucreYuksekligi = math.max(64.0, 2 + 6 + 26 + cubuklar + 4 + 2);

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
      decoration: BoxDecoration(
        color: Renkler.arkaPlan,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Renkler.kenarlik),
        boxShadow: const [BoxShadow(color: Color(0x120E1424), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final kisa in const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'])
                Expanded(
                  child: Text(
                    kisa,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Renkler.griMetin),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisExtent: hucreYuksekligi),
            itemCount: gunler.length,
            itemBuilder: (context, i) {
              final gun = gunler[i];
              final ayinGunu = gun.month == ay.month;
              return _GunHucresi(
                gun: gun,
                ayinGunu: ayinGunu,
                // Arka planı vurgulanan gün her zaman bugündür (en son açılan gün değil)
                secili: ayinGunu && Tarih.gunFarki(gun, bugun) == 0,
                planlar: depo.planlar(gun) ?? const [],
                cubukYuksekligi: cubukYuksekligi,
                sik: sik,
                onTap: ayinGunu ? () => gunSecildi(gun) : null,
              );
            },
          ),
          if (hata != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  const Icon(Icons.cloud_off_rounded, size: 18, color: Renkler.griMetin),
                  const SizedBox(width: 8),
                  Expanded(child: Text(hata, style: const TextStyle(fontSize: 13, color: Renkler.griMetin))),
                  TextButton(onPressed: () => depo.ayYukle(ay, yenile: true), child: const Text('Tekrar dene')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GunHucresi extends StatelessWidget {
  final DateTime gun;
  final bool ayinGunu;
  final bool secili;
  final List<Plan> planlar;
  final double cubukYuksekligi;
  final bool sik;
  // Ay dışındaki günlerde null: dokunulmaz
  final VoidCallback? onTap;

  const _GunHucresi({
    required this.gun,
    required this.ayinGunu,
    required this.secili,
    required this.planlar,
    required this.cubukYuksekligi,
    required this.sik,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Sığmayan planlar son çubukta "+n" olarak gösterilir
    final tasma = planlar.length > AyTakvimi._enFazlaCubuk;
    final gorunenler = tasma ? planlar.take(AyTakvimi._enFazlaCubuk - 1).toList() : planlar;
    final basliklar = [for (final p in planlar) p.baslik].join(', ');

    return Semantics(
      button: ayinGunu,
      selected: secili,
      label: '${gun.day} ${Tarih.ayAdi(gun)}${basliklar.isEmpty ? '' : ': $basliklar'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: secili ? Renkler.seciliGunZemini : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 26,
                    child: Center(
                      child: Text(
                        '${gun.day}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: secili ? FontWeight.w700 : FontWeight.w500,
                          color: ayinGunu ? Renkler.koyuMetin : Renkler.ayDisiGun,
                        ),
                      ),
                    ),
                  ),
                  if (planlar.isNotEmpty) const SizedBox(height: 6),
                  for (var i = 0; i < gorunenler.length; i++) ...[
                    if (i > 0) const SizedBox(height: 3),
                    _PlanCubugu(
                      yazi: gorunenler[i].baslik,
                      zemin: gorunenler[i].zeminRengi,
                      renk: gorunenler[i].yaziRengi,
                      soluk: gorunenler[i].tamamlandi || !ayinGunu,
                      yukseklik: cubukYuksekligi,
                      sik: sik,
                    ),
                  ],
                  if (tasma) ...[
                    const SizedBox(height: 3),
                    _PlanCubugu(
                      yazi: '+${planlar.length - gorunenler.length}',
                      zemin: Renkler.acikGriZemin,
                      renk: Renkler.griMetin,
                      soluk: !ayinGunu,
                      yukseklik: cubukYuksekligi,
                      sik: sik,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Gün hücresindeki tek plan: planın renginde, köşeleri yuvarlak küçük çubuk
class _PlanCubugu extends StatelessWidget {
  final String yazi;
  final Color zemin;
  final Color renk;
  // Tamamlanan planlar ve ay dışındaki günler soluk görünür
  final bool soluk;
  final double yukseklik;
  final bool sik;

  const _PlanCubugu({
    required this.yazi,
    required this.zemin,
    required this.renk,
    required this.soluk,
    required this.yukseklik,
    required this.sik,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: soluk ? 0.55 : 1,
      child: Container(
        height: yukseklik,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(8)),
        child: Text(
          yazi,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: TextStyle(fontSize: sik ? 9 : 10, height: 1.15, fontWeight: FontWeight.w700, color: renk),
        ),
      ),
    );
  }
}
