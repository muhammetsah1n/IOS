import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modeller/aliskanlik.dart';
import '../servisler/aliskanlik_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import '../yardimcilar/emoji_rengi.dart';
import '../yardimcilar/tarih.dart';
import 'aliskanlik_satiri.dart';
import 'durum_mesajlari.dart';

// Alışkanlık kartının açılan ayrıntısı: ay adımlayıcı, bugünkü miktar, ayın istatistikleri
// (hedef tuttu, günlük ortalama, en uzun seri) ve aylık takvim (ısı haritası).
// Günler ve istatistikler API'den gelir (GET /aliskanliklar/{id}/aylik).
class AliskanlikAyrintisi extends StatelessWidget {
  final Aliskanlik aliskanlik;
  // Gösterilen ayın ilk günü
  final DateTime ay;
  final ValueChanged<DateTime> ayDegisti;

  const AliskanlikAyrintisi({super.key, required this.aliskanlik, required this.ay, required this.ayDegisti});

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<AliskanlikDeposu>();
    final a = aliskanlik;
    final bugun = depo.bugun;
    final ayAnahtari = Tarih.ayAnahtari(ay);
    final gorunum = depo.aylik(a.id, ayAnahtari);
    final hata = depo.aylikHatasi(a.id, ayAnahtari);
    final bugunkuMiktar = depo.miktar(a.id, bugun);

    // Alışkanlığın eklendiği aydan öncesine ve gelecek aylara gidilmez
    final ilkAy = a.olusturmaTarihi ?? bugun;
    final oncekiVar = Tarih.ayFarki(ay, ilkAy) > 0;
    final sonrakiVar = Tarih.ayFarki(ay, bugun) < 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Üst: emoji, ay adımlayıcı ve alışkanlığın adı
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Row(
              children: [
                Text(a.emoji, style: const TextStyle(fontSize: 44, height: 1, shadows: AliskanlikEmojisi.golge)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          _AyOku(
                            ileri: false,
                            etkin: oncekiVar,
                            onTap: () => ayDegisti(DateTime(ay.year, ay.month - 1)),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Aylık · ${Tarih.ayYil(ay)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Renkler.griMetin,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _AyOku(
                            ileri: true,
                            etkin: sonrakiVar,
                            onTap: () => ayDegisti(DateTime(ay.year, ay.month + 1)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Tema.baslik(boyut: 26).copyWith(height: 1.1, letterSpacing: -0.52),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Bugünkü miktar ve ilerleme çubuğu
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: Renkler.acikGriZemin, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'Bugün',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Renkler.griMetin),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$bugunkuMiktar / ${a.hedef}${a.birim.isEmpty ? '' : ' ${a.birim}'}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IlerlemeCubugu(oran: a.oran(bugunkuMiktar), tamam: a.hedefTuttu(bugunkuMiktar), yukseklik: 6),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Ayın istatistikleri
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Istatistik(
                  etiket: 'Hedef tuttu',
                  deger: gorunum == null ? '–' : '${gorunum.hedefTuttu}/${gorunum.sayilanGun}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Istatistik(
                  etiket: 'Günlük ort.',
                  deger: gorunum == null ? '–' : ortalamaMetni(gorunum.gunlukOrtalama),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Istatistik(etiket: 'En uzun seri', deger: gorunum == null ? '–' : '${gorunum.enUzunSeri} gün'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            decoration: BoxDecoration(
              color: Renkler.arkaPlan,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Renkler.kenarlik),
              boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
            ),
            child: hata != null
                ? HataMesaji(mesaj: hata, tekrarDene: () => depo.aylikYukle(a.id, ayAnahtari, yenile: true))
                : gorunum == null
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
                  )
                : AylikIsiHaritasi(aliskanlik: a, gorunum: gorunum, bugun: bugun),
          ),
        ],
      ),
    );
  }

  // 2.7 → "2,7"; 3.0 → "3"
  static String ortalamaMetni(double ortalama) {
    final metin = ortalama == ortalama.roundToDouble() ? '${ortalama.round()}' : ortalama.toStringAsFixed(1);
    return metin.replaceAll('.', ',');
  }
}

// Ay adımlayıcıdaki küçük ok butonu (24 px görünür, dokunma alanı 40 px)
class _AyOku extends StatelessWidget {
  final bool ileri;
  final bool etkin;
  final VoidCallback onTap;

  const _AyOku({required this.ileri, required this.etkin, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ileri ? 'Sonraki ay' : 'Önceki ay',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: etkin ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Opacity(
            opacity: etkin ? 1 : 0.35,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(color: Renkler.acikGriZemin, shape: BoxShape.circle),
              child: Icon(
                ileri ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                size: 18,
                color: Renkler.koyuMetin,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Istatistik extends StatelessWidget {
  final String etiket;
  final String deger;

  const _Istatistik({required this.etiket, required this.deger});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Renkler.acikGriZemin, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiket, style: const TextStyle(fontSize: 12, color: Renkler.griMetin)),
          const SizedBox(height: 4),
          // Dar ekranda sığmazsa küçülür
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(deger, style: Tema.baslik(boyut: 20).copyWith(color: Renkler.koyuMetin)),
          ),
        ],
      ),
    );
  }
}

// Ayın takvimi: her gün, o gün yapılan miktara göre emojinin renginde boyanır.
// Hedef tuttuysa tam renk, kısmen yapıldıysa açık ton, hiç yapılmadıysa gri; sayılmayan günler soluk.
class AylikIsiHaritasi extends StatelessWidget {
  final Aliskanlik aliskanlik;
  final AylikGorunum gorunum;
  final DateTime bugun;

  const AylikIsiHaritasi({super.key, required this.aliskanlik, required this.gorunum, required this.bugun});

  static const _bosZemin = Color(0xFFEEF1F5);
  static const _pasifZemin = Color(0xFFF6F7F9);
  static const _pasifYazi = Color(0xFFA9A6A2);

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<AliskanlikDeposu>();
    final gunler = gorunum.gunler;
    // Ay pazartesiden başlamıyorsa önceki boş hücreler
    final bosluk = gunler.isEmpty ? 0 : gunler.first.$1.weekday - 1;

    return FutureBuilder<Color>(
      future: EmojiRengi.bul(aliskanlik.emoji),
      initialData: EmojiRengi.varsayilan,
      builder: (context, durum) {
        final renk = durum.data ?? EmojiRengi.varsayilan;
        return Semantics(
          container: true,
          label: '${aliskanlik.ad} aylık görünüm',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (final (i, ad) in const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'].indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ad,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Renkler.griMetin),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < bosluk; i++) const SizedBox.shrink(),
                  for (final (gun, miktar, sayildi) in gunler)
                    _hucre(gun, depo.bilinenMiktar(aliskanlik.id, gun) ?? miktar, sayildi, renk),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _Aciklama(renk: renk, metin: 'Hedef tamam'),
                  _Aciklama(renk: EmojiRengi.acik(renk, 0.5), metin: 'Kısmen'),
                  const _Aciklama(renk: _bosZemin, metin: 'Yok'),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _hucre(DateTime gun, int miktar, bool sayildi, Color renk) {
    final bugunMu = Tarih.gunFarki(gun, bugun) == 0;
    final Color zemin;
    final Color yazi;
    String deger = '$miktar';
    if (!sayildi && miktar == 0) {
      // Gelecek günler ve alışkanlık eklenmeden önceki günler
      zemin = _pasifZemin;
      yazi = _pasifYazi;
      deger = '';
    } else if (aliskanlik.hedefTuttu(miktar)) {
      zemin = renk;
      yazi = EmojiRengi.yaziRengi(zemin);
    } else if (miktar > 0) {
      zemin = EmojiRengi.acik(renk, 0.2 + 0.5 * aliskanlik.oran(miktar));
      yazi = EmojiRengi.yaziRengi(zemin);
    } else {
      zemin = _bosZemin;
      yazi = Renkler.griMetin;
    }

    return Semantics(
      container: true,
      label: '${gun.day} ${Tarih.ayAdi(gun)}: $miktar',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: zemin,
          borderRadius: BorderRadius.circular(10),
          // Bugün beyaz ve lacivert çift halkayla işaretlenir
          boxShadow: bugunMu
              ? const [
                  BoxShadow(color: Renkler.arkaPlan, spreadRadius: 2),
                  BoxShadow(color: Renkler.lacivert, spreadRadius: 4),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${gun.day}',
                style: TextStyle(fontSize: 12, height: 1, fontWeight: FontWeight.w700, color: yazi),
              ),
              if (deger.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  deger,
                  style: TextStyle(
                    fontSize: 9,
                    height: 1,
                    fontWeight: FontWeight.w500,
                    color: yazi.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Aciklama extends StatelessWidget {
  final Color renk;
  final String metin;

  const _Aciklama({required this.renk, required this.metin});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 6),
        Text(metin, style: const TextStyle(fontSize: 11, color: Renkler.griMetin)),
      ],
    );
  }
}
