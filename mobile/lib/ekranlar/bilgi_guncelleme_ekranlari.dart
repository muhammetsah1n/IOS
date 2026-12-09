import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/alt_sayfa.dart';
import '../bilesenler/basari_penceresi.dart';
import '../bilesenler/butonlar.dart';
import '../modeller/kullanici.dart';
import '../servisler/api_servisi.dart';
import '../servisler/oturum.dart';
import '../servisler/profil_servisi.dart';
import '../tema/renkler.dart';
import '../yardimcilar/dogrulayicilar.dart';

// Kullanıcı Bilgileri'ndeki "Kullanıcı adı" satırından açılır
class KullaniciAdiEkrani extends StatelessWidget {
  const KullaniciAdiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return _TekAlanliForm(
      baslik: 'Kullanıcı adı',
      aciklama: 'Uygulamada görünen kullanıcı adını güncelle.',
      ipucu: 'Kullanıcı adın',
      bilgi: 'En az 2 karakter olmalı.',
      basariMesaji: 'Kullanıcı adın güncellendi.',
      ilkDeger: (k) => k.gorunenAd,
      dogrulayici: Dogrulayicilar.kullaniciAdi,
      otomatikDoldurma: const [AutofillHints.username],
      kaydet: ProfilServisi.kullaniciAdiniGuncelle,
    );
  }
}

// Kullanıcı Bilgileri'ndeki "E-posta" satırından açılır
class EpostaEkrani extends StatelessWidget {
  const EpostaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return _TekAlanliForm(
      baslik: 'E-posta',
      aciklama: 'Hesabına bağlı e-posta adresini güncelle.',
      ipucu: 'ornek@eposta.com',
      bilgi: 'Geçerli bir e-posta adresi gir.',
      basariMesaji: 'E-posta adresin güncellendi.',
      ilkDeger: (k) => k.ePosta,
      dogrulayici: Dogrulayicilar.ePosta,
      klavye: TextInputType.emailAddress,
      otomatikDoldurma: const [AutofillHints.email],
      kaydet: ProfilServisi.ePostayiGuncelle,
    );
  }
}

// Tek alanlı güncelleme formu: alan, bilgi yazısı, Kaydet, Vazgeç ve başarı/hata kutusu
class _TekAlanliForm extends StatefulWidget {
  final String baslik;
  final String aciklama;
  final String ipucu;
  final String bilgi;
  final String basariMesaji;
  final String Function(Kullanici) ilkDeger;
  final String? Function(String?) dogrulayici;
  final TextInputType klavye;
  final List<String> otomatikDoldurma;
  final Future<Kullanici> Function(String token, String deger) kaydet;

  const _TekAlanliForm({
    required this.baslik,
    required this.aciklama,
    required this.ipucu,
    required this.bilgi,
    required this.basariMesaji,
    required this.ilkDeger,
    required this.dogrulayici,
    required this.kaydet,
    this.klavye = TextInputType.text,
    this.otomatikDoldurma = const [],
  });

  @override
  State<_TekAlanliForm> createState() => _TekAlanliFormState();
}

class _TekAlanliFormState extends State<_TekAlanliForm> {
  // Alan, kullanıcının şu anki bilgisiyle dolu gelir
  late final _alan = TextEditingController(text: widget.ilkDeger(context.read<Oturum>().kullanici!));
  bool _yukleniyor = false;
  String? _hata;

  @override
  void dispose() {
    _alan.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    FocusScope.of(context).unfocus();
    final deger = _alan.text.trim();
    final hata = widget.dogrulayici(deger);
    if (hata != null) {
      setState(() => _hata = hata);
      return;
    }

    final oturum = context.read<Oturum>();
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final kullanici = await widget.kaydet(oturum.token!, deger);
      // Profil ve Gün sayfasındaki ad/e-posta da hemen değişir
      oturum.kullaniciyiGuncelle(kullanici);
      if (mounted) basariPenceresiGoster(context, widget.basariMesaji);
    } on ApiHatasi catch (hata) {
      if (!mounted || oturumDustuyseCik(context, hata)) return;
      setState(() => _hata = hata.mesaj);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AltSayfaIskeleti(
      baslik: widget.baslik,
      geriEtiketi: 'Kullanıcı bilgilerine dön',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            Text(widget.aciklama, style: const TextStyle(fontSize: 15, height: 1.45, color: Renkler.griMetin)),
            const SizedBox(height: 24),
            ProfilFormAlani(
              etiket: widget.baslik,
              ipucu: widget.ipucu,
              controller: _alan,
              hatali: _hata != null,
              klavye: widget.klavye,
              islem: TextInputAction.done,
              otomatikDoldurma: widget.otomatikDoldurma,
              // Yazmaya başlayınca eski hata mesajı kalkar
              degisti: (_) {
                if (_hata != null) setState(() => _hata = null);
              },
            ),
            const SizedBox(height: 12),
            Text(widget.bilgi, style: const TextStyle(fontSize: 13, height: 1.4, color: Renkler.griMetin)),
            const SizedBox(height: 24),
            AnaButon(yazi: 'Kaydet', onPressed: _kaydet, yukleniyor: _yukleniyor, yaziBoyutu: 17),
            const SizedBox(height: 12),
            VazgecBaglantisi(onTap: () => Navigator.of(context).pop()),
            if (_hata != null) ...[const SizedBox(height: 12), DurumKutusu(mesaj: _hata!, hata: true)],
          ],
        ),
      ),
    );
  }
}
