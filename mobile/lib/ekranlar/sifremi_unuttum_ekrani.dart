import 'package:flutter/material.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/form_alani.dart';
import '../bilesenler/giris_iskeleti.dart';
import '../servisler/api_servisi.dart';
import '../servisler/sifre_sifirlama_servisi.dart';
import '../yardimcilar/dogrulayicilar.dart';
import 'kod_ekrani.dart';

// Şifre sıfırlamanın 1. adımı: e-posta girilir, API o adrese 6 haneli kod gönderir.
// Giriş ekranındaki "Şifremi unuttum" bağlantısından açılır.
class SifremiUnuttumEkrani extends StatefulWidget {
  const SifremiUnuttumEkrani({super.key});

  @override
  State<SifremiUnuttumEkrani> createState() => _SifremiUnuttumEkraniState();
}

class _SifremiUnuttumEkraniState extends State<SifremiUnuttumEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _ePosta = TextEditingController();
  bool _yukleniyor = false;

  @override
  void dispose() {
    _ePosta.dispose();
    super.dispose();
  }

  Future<void> _kodGonder() async {
    if (!_formAnahtari.currentState!.validate()) return;
    final ePosta = _ePosta.text.trim().toLowerCase();

    setState(() => _yukleniyor = true);
    try {
      await SifreSifirlamaServisi.kodGonder(ePosta);
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(hata.mesaj)));
      // 429: bu adrese az önce kod gönderilmiş; o kodla devam edilebilir
      if (hata.durumKodu != 429) return;
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => KodEkrani(ePosta: ePosta)));
  }

  @override
  Widget build(BuildContext context) {
    return GirisIskeleti(
      arkaPlan: 'assets/images/arkaplan_sifre.svg',
      geri: () => Navigator.of(context).pop(),
      geriEtiketi: 'Girişe dön',
      child: Form(
        key: _formAnahtari,
        child: Column(
          children: [
            const GirisBasligi(
              baslik: 'Şifreni mi unuttun?',
              aciklama: Text('E-posta adresini gir, sana şifreni yenilemen için 6 haneli bir kod gönderelim.'),
            ),
            const SizedBox(height: 24),
            FormAlani(
              etiket: 'E-posta',
              ipucu: 'ornek@eposta.com',
              controller: _ePosta,
              dogrulayici: Dogrulayicilar.ePosta,
              klavye: TextInputType.emailAddress,
              islem: TextInputAction.done,
              otomatikDoldurma: const [AutofillHints.email],
            ),
            const SizedBox(height: 12),
            AnaButon(yazi: 'Kod gönder', onPressed: _kodGonder, yukleniyor: _yukleniyor),
            const SizedBox(height: 12),
            AltBaglantiSatiri(
              soru: 'Şifreni hatırladın mı?',
              baglanti: 'Giriş yap',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
