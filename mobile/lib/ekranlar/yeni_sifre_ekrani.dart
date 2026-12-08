import 'package:flutter/material.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/form_alani.dart';
import '../bilesenler/giris_iskeleti.dart';
import '../servisler/api_servisi.dart';
import '../servisler/sifre_sifirlama_servisi.dart';
import '../yardimcilar/dogrulayicilar.dart';

// Şifre sıfırlamanın 3. adımı: yeni şifre iki kez yazılır.
// Kod, yeni şifreyle birlikte API'ye bir kez daha gönderilir; başarılı olunca giriş ekranına dönülür.
class YeniSifreEkrani extends StatefulWidget {
  final String ePosta;
  final String kod;

  const YeniSifreEkrani({super.key, required this.ePosta, required this.kod});

  @override
  State<YeniSifreEkrani> createState() => _YeniSifreEkraniState();
}

class _YeniSifreEkraniState extends State<YeniSifreEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _sifre = TextEditingController();
  final _sifreTekrar = TextEditingController();
  // İki alan aynı göz butonuyla birlikte açılıp kapanır (Kayıt ol ekranındaki gibi)
  bool _sifreGorunur = false;
  bool _yukleniyor = false;

  @override
  void dispose() {
    _sifre.dispose();
    _sifreTekrar.dispose();
    super.dispose();
  }

  // Şifremi unuttum, Kod ve Yeni şifre ekranları kapanır; altta giriş ekranı kalır
  void _giriseDon() => Navigator.of(context).popUntil((sayfa) => sayfa.isFirst);

  Future<void> _guncelle() async {
    if (!_formAnahtari.currentState!.validate()) return;

    setState(() => _yukleniyor = true);
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await SifreSifirlamaServisi.yeniSifreBelirle(widget.ePosta, widget.kod, _sifre.text);
      if (!mounted) return;
      _giriseDon();
      mesajlar.showSnackBar(const SnackBar(content: Text('Şifren güncellendi. Yeni şifrenle giriş yap.')));
    } on ApiHatasi catch (hata) {
      // Ör. bu sırada kodun süresi dolduysa
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gozButonu = SifreGozButonu(
      gorunur: _sifreGorunur,
      onPressed: () => setState(() => _sifreGorunur = !_sifreGorunur),
    );

    return GirisIskeleti(
      arkaPlan: 'assets/images/arkaplan_yeni.svg',
      geri: _giriseDon,
      geriEtiketi: 'Girişe dön',
      child: Form(
        key: _formAnahtari,
        child: Column(
          children: [
            const GirisBasligi(baslik: 'Yeni şifre belirle', aciklama: Text('Hesabın için yeni bir şifre seç.')),
            const SizedBox(height: 24),
            FormAlani(
              etiket: 'Yeni şifre',
              ipucu: 'En az 8 karakter',
              controller: _sifre,
              dogrulayici: Dogrulayicilar.yeniSifre,
              yardimMetni: 'En az 8 karakter olmalı.',
              gizli: !_sifreGorunur,
              otomatikDoldurma: const [AutofillHints.newPassword],
              sagIkon: gozButonu,
            ),
            const SizedBox(height: 12),
            FormAlani(
              etiket: 'Yeni şifre tekrar',
              ipucu: '••••••••',
              controller: _sifreTekrar,
              dogrulayici: (deger) => Dogrulayicilar.sifreTekrar(deger, _sifre.text),
              gizli: !_sifreGorunur,
              islem: TextInputAction.done,
              otomatikDoldurma: const [AutofillHints.newPassword],
              sagIkon: gozButonu,
            ),
            const SizedBox(height: 12),
            AnaButon(yazi: 'Şifreyi güncelle', onPressed: _guncelle, yukleniyor: _yukleniyor),
            const SizedBox(height: 12),
            AltBaglantiSatiri(soru: 'Vazgeçtin mi?', baglanti: 'Giriş yap', onTap: _giriseDon),
          ],
        ),
      ),
    );
  }
}
