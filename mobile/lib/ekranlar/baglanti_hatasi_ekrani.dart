import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bilesenler/butonlar.dart';
import '../bilesenler/giris_iskeleti.dart';
import '../servisler/oturum.dart';

// "Beni hatırla" ile açılışta oturum geri açılırken sunucuya ulaşılamazsa gösterilir.
// Kayıtlı token silinmez; bağlantı gelince "Tekrar dene" ile kaldığı yerden devam edilir.
class BaglantiHatasiEkrani extends StatefulWidget {
  const BaglantiHatasiEkrani({super.key});

  @override
  State<BaglantiHatasiEkrani> createState() => _BaglantiHatasiEkraniState();
}

class _BaglantiHatasiEkraniState extends State<BaglantiHatasiEkrani> {
  bool _deneniyor = false;

  Future<void> _tekrarDene() async {
    setState(() => _deneniyor = true);
    // Başarılı olursa bu ekran kapanır ve uygulama açılır
    await context.read<Oturum>().baslat();
    if (mounted) setState(() => _deneniyor = false);
  }

  @override
  Widget build(BuildContext context) {
    return GirisIskeleti(
      arkaPlan: 'assets/images/arkaplan_giris.svg',
      child: Column(
        children: [
          const GirisBasligi(
            baslik: 'Sunucuya bağlanılamadı',
            aciklama: Text('İnternet bağlantını kontrol et. Sunucu kapalı olabilir; biraz sonra tekrar dene.'),
          ),
          const SizedBox(height: 28),
          AnaButon(yazi: 'Tekrar dene', yukleniyor: _deneniyor, onPressed: _tekrarDene),
          const SizedBox(height: 12),
          // Başka bir hesapla girmek isteyen için
          TextButton(
            onPressed: _deneniyor ? null : () => context.read<Oturum>().cikisYap(),
            child: const Text('Giriş ekranına dön'),
          ),
        ],
      ),
    );
  }
}
