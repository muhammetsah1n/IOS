import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../servisler/aliskanlik_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'aliskanlik_satiri.dart';
import 'gun_plani.dart' show BilgiMesaji;

// Gün kartındaki "Alışkanlıklar" bölümü: o günün miktarları + / − ile girilir.
// Bu bölümde kalem (düzenleme) yoktur; alışkanlıklar Alışkanlıklar sekmesinde eklenir ve düzenlenir.
class GununAliskanliklari extends StatelessWidget {
  final DateTime gun;

  const GununAliskanliklari({super.key, required this.gun});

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
        ..._icerik(context),
      ],
    );
  }

  List<Widget> _icerik(BuildContext context) {
    final depo = context.watch<AliskanlikDeposu>();
    final aliskanliklar = depo.aliskanliklar;
    final hata = depo.listeHatasi ?? depo.gunHatasi(gun);

    if (hata != null) {
      return [
        BilgiMesaji(
          ikon: Icons.cloud_off_rounded,
          mesaj: hata,
          buton: TextButton(
            onPressed: () {
              depo.yukle(yenile: depo.listeHatasi != null);
              depo.gunleriYukle(gun, gun, yenile: true);
            },
            child: const Text('Tekrar dene'),
          ),
        ),
      ];
    }
    if (aliskanliklar == null || !depo.gunYuklendi(gun)) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
        ),
      ];
    }
    if (aliskanliklar.isEmpty) {
      return const [
        BilgiMesaji(
          ikon: Icons.autorenew_rounded,
          mesaj: 'Henüz alışkanlık yok. Alışkanlıklar sayfasından ya da + ile ekleyebilirsin.',
        ),
      ];
    }

    return [
      for (final a in aliskanliklar)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AliskanlikKutusu(
            child: AliskanlikSatiri(
              aliskanlik: a,
              miktar: depo.miktar(a.id, gun),
              miktarDegisti: (miktar) => depo.miktarAyarla(a.id, gun, miktar),
            ),
          ),
        ),
    ];
  }
}
