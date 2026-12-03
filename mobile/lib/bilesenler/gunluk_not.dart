import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../servisler/api_servisi.dart';
import '../servisler/not_deposu.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'gun_plani.dart' show BilgiMesaji;

// Gün kartındaki "Günlük not" bölümü: güne en fazla 500 karakterlik bir not yazılır.
// Not, yazmaya ara verilince kendiliğinden kaydedilir; alan boşaltılırsa not silinir.
class GunlukNot extends StatelessWidget {
  static const enFazla = 500;

  final DateTime gun;

  const GunlukNot({super.key, required this.gun});

  @override
  Widget build(BuildContext context) {
    final depo = context.watch<NotDeposu>();
    final kayitli = depo.not(gun);
    final hata = depo.hata(gun);

    final Widget icerik;
    if (hata != null) {
      icerik = BilgiMesaji(
        ikon: Icons.cloud_off_rounded,
        mesaj: hata,
        buton: TextButton(onPressed: () => depo.yukle(gun, yenile: true), child: const Text('Tekrar dene')),
      );
    } else if (kayitli == null) {
      icerik = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: Renkler.lacivert)),
      );
    } else {
      icerik = Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: Renkler.arkaPlan,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Renkler.kenarlik),
          boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
        ),
        child: NotAlani(key: ValueKey('not-${gun.year}-${gun.month}-${gun.day}'), gun: gun, kayitli: kayitli),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 36,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Günlük not',
              style: Tema.baslik(boyut: 18, kalinlik: FontWeight.w600).copyWith(color: Renkler.koyuMetin),
            ),
          ),
        ),
        const SizedBox(height: 10),
        icerik,
      ],
    );
  }
}

// Not yazı alanı ve altındaki "n / 500" sayacı.
// Yazmaya 800 ms ara verilince, alandan çıkınca ya da gün kartı kapanırken kaydedilir.
class NotAlani extends StatefulWidget {
  final DateTime gun;
  // Kayıtlı not ('' ise not yok)
  final String kayitli;

  const NotAlani({super.key, required this.gun, required this.kayitli});

  @override
  State<NotAlani> createState() => _NotAlaniState();
}

class _NotAlaniState extends State<NotAlani> {
  static const _bekleme = Duration(milliseconds: 800);

  late final TextEditingController _metin = TextEditingController(text: widget.kayitli);
  final FocusNode _odak = FocusNode();
  Timer? _zamanlayici;
  // Aynı metin iki kez gönderilmesin diye son kaydedilen hali
  late String _sonKaydedilen = widget.kayitli;

  // Kapanırken context kullanılamadığı için baştan alınır
  late NotDeposu _depo;
  late ScaffoldMessengerState _mesajlar;

  @override
  void initState() {
    super.initState();
    _odak.addListener(() {
      if (!_odak.hasFocus) _kaydet();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _depo = context.read<NotDeposu>();
    _mesajlar = ScaffoldMessenger.of(context);
  }

  @override
  void didUpdateWidget(NotAlani eski) {
    super.didUpdateWidget(eski);
    // Not başka yerden değişince (ör. Genel ekleme penceresinden ya da kayıt hata verip geri alınınca)
    // kullanıcı yazmıyorsa alan da güncellenir
    if (widget.kayitli != eski.kayitli && !_odak.hasFocus && widget.kayitli != _metin.text) {
      _metin.text = widget.kayitli;
      _sonKaydedilen = widget.kayitli;
    }
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    // Gün değiştirilince ya da sayfa kapanınca yazılan ama kaydedilmeyen metin gönderilir
    if (_metin.text != _sonKaydedilen) {
      final depo = _depo;
      final mesajlar = _mesajlar;
      final gun = widget.gun;
      final metin = _metin.text;
      WidgetsBinding.instance.addPostFrameCallback((_) => _gonder(depo, mesajlar, gun, metin));
    }
    _metin.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _degisti(String _) {
    setState(() {});
    _zamanlayici?.cancel();
    _zamanlayici = Timer(_bekleme, _kaydet);
  }

  void _kaydet() {
    _zamanlayici?.cancel();
    if (!mounted || _metin.text == _sonKaydedilen) return;
    _sonKaydedilen = _metin.text;
    _gonder(_depo, _mesajlar, widget.gun, _metin.text);
  }

  static Future<void> _gonder(NotDeposu depo, ScaffoldMessengerState mesajlar, DateTime gun, String metin) async {
    try {
      await depo.kaydet(gun, metin);
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text('Not kaydedilemedi. ${hata.mesaj}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uzunluk = _metin.text.characters.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 132),
          child: TextField(
            controller: _metin,
            focusNode: _odak,
            onChanged: _degisti,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(GunlukNot.enFazla)],
            style: const TextStyle(fontSize: 15, height: 1.55, color: Renkler.koyuMetin),
            decoration: Tema.sadeAlan(
              ipucu: 'Bugün nasıl geçti? Kendine bir not bırak...',
              ipucuStili: TextStyle(fontSize: 15, height: 1.55, color: Renkler.griMetin.withValues(alpha: 0.7)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        NotSayaci(uzunluk: uzunluk),
      ],
    );
  }
}

// "n / 500" sayacı; sınıra yaklaşınca bakır, sınırda kırmızı olur
class NotSayaci extends StatelessWidget {
  final int uzunluk;

  const NotSayaci({super.key, required this.uzunluk});

  @override
  Widget build(BuildContext context) {
    final renk = uzunluk >= GunlukNot.enFazla
        ? Renkler.hata
        : uzunluk >= 450
            ? Renkler.bakir
            : Renkler.griMetin;

    return Semantics(
      liveRegion: true,
      child: Text(
        '$uzunluk / ${GunlukNot.enFazla}',
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: 12, height: 1, fontWeight: FontWeight.w600, color: renk),
      ),
    );
  }
}
