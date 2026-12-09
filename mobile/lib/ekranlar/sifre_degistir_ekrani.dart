import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/alt_sayfa.dart';
import '../bilesenler/basari_penceresi.dart';
import '../bilesenler/butonlar.dart';
import '../bilesenler/form_alani.dart';
import '../servisler/api_servisi.dart';
import '../servisler/oturum.dart';
import '../servisler/profil_servisi.dart';
import '../tema/renkler.dart';

// Kullanıcı Bilgileri'ndeki "Şifre değiştir" satırından açılır.
// Eski şifrenin doğruluğu yalnızca API'de kontrol edilir.
class SifreDegistirEkrani extends StatefulWidget {
  const SifreDegistirEkrani({super.key});

  @override
  State<SifreDegistirEkrani> createState() => _SifreDegistirEkraniState();
}

// Hangi alanın kırmızı çerçeveleneceği
enum _HataliAlan { eski, yeni, tekrar }

class _SifreDegistirEkraniState extends State<SifreDegistirEkrani> {
  final _eski = TextEditingController();
  final _yeni = TextEditingController();
  final _tekrar = TextEditingController();
  // Tasarımda her alanın kendi göster/gizle butonu var
  bool _eskiGorunur = false;
  bool _yeniGorunur = false;
  bool _tekrarGorunur = false;
  bool _yukleniyor = false;
  String? _hata;
  _HataliAlan? _hataliAlan;

  @override
  void dispose() {
    _eski.dispose();
    _yeni.dispose();
    _tekrar.dispose();
    super.dispose();
  }

  // Formdaki ilk hatayı bulur; hata yoksa null
  (String, _HataliAlan)? _dogrula() {
    if (_eski.text.isEmpty) return ('Eski şifreni gir.', _HataliAlan.eski);
    if (_yeni.text.length < 8) return ('Yeni şifre en az 8 karakter olmalı.', _HataliAlan.yeni);
    if (_tekrar.text != _yeni.text) return ('Yeni şifreler eşleşmiyor.', _HataliAlan.tekrar);
    return null;
  }

  Future<void> _kaydet() async {
    FocusScope.of(context).unfocus();
    final hata = _dogrula();
    if (hata != null) {
      setState(() {
        _hata = hata.$1;
        _hataliAlan = hata.$2;
      });
      return;
    }

    setState(() {
      _yukleniyor = true;
      _hata = null;
      _hataliAlan = null;
    });
    try {
      await ProfilServisi.sifreyiDegistir(
        context.read<Oturum>().token!,
        eskiSifre: _eski.text,
        yeniSifre: _yeni.text,
      );
      if (!mounted) return;
      // Şifreler ekranda kalmasın
      _eski.clear();
      _yeni.clear();
      _tekrar.clear();
      basariPenceresiGoster(context, 'Şifren değiştirildi.');
    } on ApiHatasi catch (hata) {
      if (!mounted || oturumDustuyseCik(context, hata)) return;
      setState(() {
        _hata = hata.mesaj;
        // 400: eski şifre yanlış
        _hataliAlan = hata.durumKodu == 400 ? _HataliAlan.eski : null;
      });
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _degisti(String _) {
    if (_hata == null) return;
    setState(() {
      _hata = null;
      _hataliAlan = null;
    });
  }

  Widget _alan({
    required String etiket,
    required String ipucu,
    required TextEditingController controller,
    required _HataliAlan alan,
    required bool gorunur,
    required VoidCallback gosterGizle,
    required String otomatikDoldurma,
    TextInputAction islem = TextInputAction.next,
  }) {
    return ProfilFormAlani(
      etiket: etiket,
      ipucu: ipucu,
      controller: controller,
      hatali: _hataliAlan == alan,
      gizli: !gorunur,
      islem: islem,
      otomatikDoldurma: [otomatikDoldurma],
      degisti: _degisti,
      sagIkon: SifreGozButonu(gorunur: gorunur, onPressed: gosterGizle),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AltSayfaIskeleti(
      baslik: 'Şifre değiştir',
      geriEtiketi: 'Kullanıcı bilgilerine dön',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Text(
                'Güvenliğin için önce eski şifreni gir, sonra yeni şifreni iki kez yaz.',
                style: TextStyle(fontSize: 15, height: 1.45, color: Renkler.griMetin),
              ),
              const SizedBox(height: 24),
              _alan(
                etiket: 'Eski şifre',
                ipucu: 'Eski şifre',
                controller: _eski,
                alan: _HataliAlan.eski,
                gorunur: _eskiGorunur,
                gosterGizle: () => setState(() => _eskiGorunur = !_eskiGorunur),
                otomatikDoldurma: AutofillHints.password,
              ),
              const SizedBox(height: 18),
              _alan(
                etiket: 'Yeni şifre',
                ipucu: 'Yeni şifre',
                controller: _yeni,
                alan: _HataliAlan.yeni,
                gorunur: _yeniGorunur,
                gosterGizle: () => setState(() => _yeniGorunur = !_yeniGorunur),
                otomatikDoldurma: AutofillHints.newPassword,
              ),
              const SizedBox(height: 18),
              _alan(
                etiket: 'Yeni şifre (tekrar)',
                ipucu: 'Yeni şifreyi tekrar yaz',
                controller: _tekrar,
                alan: _HataliAlan.tekrar,
                gorunur: _tekrarGorunur,
                gosterGizle: () => setState(() => _tekrarGorunur = !_tekrarGorunur),
                otomatikDoldurma: AutofillHints.newPassword,
                islem: TextInputAction.done,
              ),
              const SizedBox(height: 12),
              const Text(
                'Şifre en az 8 karakter olmalı ve iki yeni şifre aynı olmalı.',
                style: TextStyle(fontSize: 13, height: 1.4, color: Renkler.griMetin),
              ),
              const SizedBox(height: 24),
              AnaButon(yazi: 'Kaydet', onPressed: _kaydet, yukleniyor: _yukleniyor, yaziBoyutu: 17),
              const SizedBox(height: 12),
              VazgecBaglantisi(onTap: () => Navigator.of(context).pop()),
              if (_hata != null) ...[const SizedBox(height: 12), DurumKutusu(mesaj: _hata!, hata: true)],
            ],
          ),
        ),
      ),
    );
  }
}
