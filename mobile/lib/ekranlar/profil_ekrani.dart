import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/ayar_karti.dart';
import '../bilesenler/cizgi_ikon.dart';
import '../bilesenler/profil_basligi.dart';
import '../modeller/kullanici.dart';
import '../servisler/oturum.dart';
import '../tema/renkler.dart';
import 'bilgi_guncelleme_ekranlari.dart';
import 'foto_yukleme_ekrani.dart';
import 'sifre_degistir_ekrani.dart';
import 'yonetim_ekrani.dart';

// Profil sekmesi. İki görünümü var:
// - Profil ayarları: Kullanıcı Bilgileri, (yalnızca yöneticide) Yönetim Paneli,
//   Tema / Çıkartmalarım / Yıllık Takvimim, Çıkış yap
// - Kullanıcı Bilgileri: Kullanıcı adı, E-posta, Şifre değiştir
// İkisinde de üstte kapak ve profil fotoğrafı vardır, alt menü görünür kalır.
// Satırlardan açılan düzenleme sayfaları alt menünün üstüne tam ekran açılır.
class ProfilEkrani extends StatelessWidget {
  // Kullanıcı Bilgileri açık mı; Android geri tuşu da kapatabilsin diye AnaIskelet'te tutulur
  final bool bilgilerAcik;
  final ValueChanged<bool> bilgilerAcikDegisti;
  // Kapaktaki geri butonu: Gün sekmesine döner
  final VoidCallback geriDon;

  const ProfilEkrani({
    super.key,
    required this.bilgilerAcik,
    required this.bilgilerAcikDegisti,
    required this.geriDon,
  });

  void _ac(BuildContext context, Widget sayfa) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => sayfa));
  }

  @override
  Widget build(BuildContext context) {
    final kullanici = context.watch<Oturum>().kullanici;
    // Çıkış yapılırken ekran kapanmadan önce bir kez daha çizilebilir
    if (kullanici == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfilBasligi(
            kullanici: kullanici,
            geri: bilgilerAcik ? () => bilgilerAcikDegisti(false) : geriDon,
            geriEtiketi: bilgilerAcik ? 'Profil ayarlarına dön' : 'Geri',
            kapakDuzenle: () => _ac(context, const FotoYuklemeEkrani(tur: FotoTuru.kapak)),
            fotoDegistir: () => _ac(context, const FotoYuklemeEkrani(tur: FotoTuru.profil)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: bilgilerAcik
                  ? _KullaniciBilgileri(key: const ValueKey('bilgiler'), kullanici: kullanici, ac: _ac)
                  : _ProfilAyarlari(
                      key: const ValueKey('ayarlar'),
                      yonetici: kullanici.yoneticiMi,
                      bilgileriAc: () => bilgilerAcikDegisti(true),
                      yonetimiAc: () => _ac(context, const YonetimEkrani()),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilAyarlari extends StatelessWidget {
  // Yönetim Paneli satırı yalnızca yöneticiye gösterilir (API de rolü ayrıca kontrol eder)
  final bool yonetici;
  final VoidCallback bilgileriAc;
  final VoidCallback yonetimiAc;

  const _ProfilAyarlari({
    super.key,
    required this.yonetici,
    required this.bilgileriAc,
    required this.yonetimiAc,
  });

  void _yakinda(BuildContext context) {
    // Tasarımda var ama ekranları henüz tasarlanmadı
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Bu bölüm henüz hazır değil.')));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AyarKarti(
          satirlar: [
            AyarSatiri(ikon: Ikonlar.kisi, yazi: 'Kullanıcı Bilgileri', onTap: bilgileriAc),
            if (yonetici) AyarSatiri(ikon: Ikonlar.kalkan, yazi: 'Yönetim Paneli', onTap: yonetimiAc),
          ],
        ),
        const SizedBox(height: 16),
        AyarKarti(
          satirlar: [
            AyarSatiri(ikon: Ikonlar.tema, yazi: 'Tema', onTap: () => _yakinda(context)),
            AyarSatiri(ikon: Ikonlar.cikartma, yazi: 'Çıkartmalarım', onTap: () => _yakinda(context)),
            AyarSatiri(ikon: Ikonlar.yillikTakvim, yazi: 'Yıllık Takvimim', onTap: () => _yakinda(context)),
          ],
        ),
        const SizedBox(height: 16),
        AyarKarti(
          satirlar: [
            AyarSatiri(
              ikon: Ikonlar.cikis,
              yazi: 'Çıkış yap',
              renk: Renkler.hata,
              ok: false,
              // Oturum kapanınca main.dart giriş ekranını açar
              onTap: () => context.read<Oturum>().cikisYap(),
            ),
          ],
        ),
      ],
    );
  }
}

class _KullaniciBilgileri extends StatelessWidget {
  final Kullanici kullanici;
  final void Function(BuildContext, Widget) ac;

  const _KullaniciBilgileri({super.key, required this.kullanici, required this.ac});

  @override
  Widget build(BuildContext context) {
    return AyarKarti(
      satirlar: [
        AyarSatiri(
          ikon: Ikonlar.kisi,
          yazi: 'Kullanıcı adı',
          deger: kullanici.gorunenAd,
          onTap: () => ac(context, const KullaniciAdiEkrani()),
        ),
        AyarSatiri(
          ikon: Ikonlar.ePosta,
          yazi: 'E-posta',
          deger: kullanici.ePosta,
          onTap: () => ac(context, const EpostaEkrani()),
        ),
        AyarSatiri(
          ikon: Ikonlar.kilit,
          yazi: 'Şifre değiştir',
          onTap: () => ac(context, const SifreDegistirEkrani()),
        ),
      ],
    );
  }
}
