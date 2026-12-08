import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/giris_iskeleti.dart';
import '../servisler/api_servisi.dart';
import '../servisler/sifre_sifirlama_servisi.dart';
import '../tema/renkler.dart';
import '../yardimcilar/dogrulayicilar.dart';
import 'yeni_sifre_ekrani.dart';

// Şifre sıfırlamanın 2. adımı: e-postaya gelen 6 haneli kod girilir.
// Kod API'de doğrulanırsa Yeni şifre ekranına geçilir.
class KodEkrani extends StatefulWidget {
  final String ePosta;

  const KodEkrani({super.key, required this.ePosta});

  @override
  State<KodEkrani> createState() => _KodEkraniState();
}

class _KodEkraniState extends State<KodEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _kod = TextEditingController();
  // Alana dokunulunca arkadaki ••••••  ipucu kaybolur
  final _odak = FocusNode();
  bool _yukleniyor = false;
  bool _tekrarGonderildi = false;
  // API'nin döndürdüğü hata ("Kod hatalı. Lütfen tekrar dene." gibi) alanın altında gösterilir
  String? _sunucuHatasi;

  @override
  void initState() {
    super.initState();
    _odak.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kod.dispose();
    _odak.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    setState(() {
      _sunucuHatasi = null;
      _tekrarGonderildi = false;
    });
    if (!_formAnahtari.currentState!.validate()) return;
    final kod = _kod.text.trim();

    setState(() => _yukleniyor = true);
    try {
      await SifreSifirlamaServisi.koduDogrula(widget.ePosta, kod);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => YeniSifreEkrani(ePosta: widget.ePosta, kod: kod)));
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      if (hata.durumKodu == 400) {
        setState(() => _sunucuHatasi = hata.mesaj);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hata.mesaj)));
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _tekrarGonder() async {
    try {
      await SifreSifirlamaServisi.kodGonder(widget.ePosta);
      if (!mounted) return;
      _kod.clear();
      setState(() {
        _tekrarGonderildi = true;
        _sunucuHatasi = null;
      });
    } on ApiHatasi catch (hata) {
      // Ör. 429: bir dakika dolmadan tekrar istendi
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GirisIskeleti(
      arkaPlan: 'assets/images/arkaplan_sifre.svg',
      geri: () => Navigator.of(context).pop(),
      child: Form(
        key: _formAnahtari,
        child: Column(
          children: [
            GirisBasligi(
              baslik: 'Kodu gir',
              aciklama: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: widget.ePosta,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                    ),
                    const TextSpan(text: ' adresine gönderdiğimiz 6 haneli kodu gir.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Doğrulama kodu',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Renkler.griMetin),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _kod,
                  focusNode: _odak,
                  validator: Dogrulayicilar.kod,
                  forceErrorText: _sunucuHatasi,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  // Telefon, SMS/e-postadaki kodu klavyenin üstünde önerebilir
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  textAlign: TextAlign.center,
                  onChanged: (_) {
                    if (_sunucuHatasi != null) setState(() => _sunucuHatasi = null);
                  },
                  onFieldSubmitted: (_) => _gonder(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 12,
                    color: Renkler.koyuMetin,
                  ),
                  decoration: InputDecoration(
                    hintText: _odak.hasFocus ? null : '••••••',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ],
            ),
            if (_tekrarGonderildi) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: Renkler.acikGriZemin, borderRadius: BorderRadius.circular(16)),
                child: const Text(
                  'Kod tekrar gönderildi.',
                  style: TextStyle(fontSize: 14, height: 1.5, color: Renkler.lacivert),
                ),
              ),
            ],
            const SizedBox(height: 12),
            AnaButon(yazi: 'Gönder', onPressed: _gonder, yukleniyor: _yukleniyor),
            const SizedBox(height: 12),
            AltBaglantiSatiri(soru: 'Kodu almadın mı?', baglanti: 'Tekrar gönder', onTap: _tekrarGonder),
          ],
        ),
      ),
    );
  }
}
