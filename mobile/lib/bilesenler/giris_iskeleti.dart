import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'cizgi_ikon.dart';
import 'desenli_arka_plan.dart';

// Giriş, Kayıt ol ve şifre ekranlarının ortak düzeni:
// altta silikleşen çizim deseni ve ortada kaydırılabilir içerik.
// Klavye açılınca yalnızca içerik kayar; arkadaki desen yerinde kalır.
// Şifre sıfırlama ekranlarında sol üstte geri butonu da vardır.
class GirisIskeleti extends StatelessWidget {
  final String arkaPlan;
  final Widget child;
  final VoidCallback? geri;
  final String geriEtiketi;

  const GirisIskeleti({
    super.key,
    required this.arkaPlan,
    required this.child,
    this.geri,
    this.geriEtiketi = 'Geri',
  });

  @override
  Widget build(BuildContext context) {
    // Geri butonu varsa içerik onun altından başlar
    final ustBosluk = geri == null ? 40.0 : 84.0;

    return DesenliArkaPlan(
      desen: arkaPlan,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, olcu) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(28, ustBosluk, 28, 40),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: olcu.maxHeight - ustBosluk - 40),
                    child: Center(
                      child: ConstrainedBox(
                        // Tablet gibi geniş ekranlarda form çok uzamasın
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
              if (geri != null)
                Positioned(
                  top: 24,
                  left: 20,
                  child: YuvarlakDugme(cizim: Ikonlar.geri, etiket: geriEtiketi, onTap: geri!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Logo, büyük başlık ve altındaki açıklama (şifre sıfırlama ekranlarının üst kısmı)
class GirisBasligi extends StatelessWidget {
  final String baslik;
  final Widget aciklama;

  const GirisBasligi({super.key, required this.baslik, required this.aciklama});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SvgPicture.asset('assets/images/logo.svg', width: 70, height: 60),
        const SizedBox(height: 14),
        Text(baslik, textAlign: TextAlign.center, style: Tema.girisBaslik(28)),
        const SizedBox(height: 6),
        DefaultTextStyle.merge(
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, height: 1.4, color: Renkler.griMetin),
          child: aciklama,
        ),
      ],
    );
  }
}
