import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modeller/plan.dart';
import '../servisler/api_servisi.dart';
import '../servisler/plan_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/tarih.dart';
import 'plan_duzenleme_satiri.dart';
import 'plan_karti.dart';

// Gün kartındaki "Gün planı" bölümü.
// Kalem butonuyla düzenleme moduna geçilir: planlar düzenlenir, silinir, "Plan ekle" ile yenisi eklenir.
class GunPlani extends StatelessWidget {
  final DateTime gun;

  const GunPlani({super.key, required this.gun});

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<PlanDeposu>();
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
                  'Gün planı',
                  style: Tema.baslik(boyut: 18, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
                ),
              ),
              if (duzenleniyor)
                FilledButton(
                  onPressed: () {
                    // Açık yazı alanı kapanır; satırlar kapanırken değişiklikler kaydedilir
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
                  tooltip: 'Gün planını düzenle',
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Renkler.koyuMetin),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ..._icerik(context, depo, duzenleniyor),
      ],
    );
  }

  List<Widget> _icerik(BuildContext context, PlanDeposu depo, bool duzenleniyor) {
    final planlar = depo.planlar(gun);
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

    if (planlar == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
        ),
      ];
    }

    if (duzenleniyor) {
      return [
        for (final plan in planlar)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            // Anahtar, sıralama değişince yazı alanlarının başka plana geçmemesi için
            child: PlanDuzenlemeSatiri(key: ValueKey(plan.id), plan: plan),
          ),
        _PlanEkleButonu(onTap: () => _planEkle(context, depo)),
      ];
    }

    if (planlar.isEmpty) {
      final bugunMu = Tarih.apiBicimi(gun) == Tarih.apiBicimi(depo.bugun);
      return [
        BilgiMesaji(
          ikon: Icons.event_available_outlined,
          mesaj: bugunMu ? 'Bugün için plan yok.' : 'Bu gün için plan yok.',
        ),
      ];
    }

    return [
      for (final plan in planlar)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PlanKarti(
            plan: plan,
            tamamlandiDegisti: (deger) => _tamamlandiDegistir(context, depo, plan, deger),
          ),
        ),
    ];
  }

  Future<void> _planEkle(BuildContext context, PlanDeposu depo) async {
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await depo.ekle(gun);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  Future<void> _tamamlandiDegistir(BuildContext context, PlanDeposu depo, Plan plan, bool deger) async {
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await depo.guncelle(plan.copyWith(tamamlandi: deger));
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }
}

class _PlanEkleButonu extends StatelessWidget {
  final VoidCallback onTap;

  const _PlanEkleButonu({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Renkler.acikGriZemin,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 20, color: Renkler.lacivert),
              SizedBox(width: 8),
              Text('Plan ekle', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Renkler.lacivert)),
            ],
          ),
        ),
      ),
    );
  }
}

// Boş liste ve hata durumlarında gösterilen ortalanmış mesaj
class BilgiMesaji extends StatelessWidget {
  final IconData ikon;
  final String mesaj;
  final Widget? buton;

  const BilgiMesaji({super.key, required this.ikon, required this.mesaj, this.buton});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(ikon, size: 40, color: Renkler.kenarlik),
          const SizedBox(height: 10),
          Text(mesaj, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Renkler.griMetin)),
          // buton null ise listeye eklenmez
          ?buton,
        ],
      ),
    );
  }
}
