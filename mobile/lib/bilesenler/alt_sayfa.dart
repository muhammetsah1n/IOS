import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../servisler/api_servisi.dart';
import '../servisler/oturum.dart';
import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'cizgi_ikon.dart';

// Profilden açılan tam ekran sayfaların ortak düzeni (Kullanıcı adı, E-posta, Şifre değiştir,
// fotoğraf yükleme): üstte geri butonu ve ortalanmış başlık, altında kaydırılabilir içerik.
class AltSayfaIskeleti extends StatelessWidget {
  final String baslik;
  final String geriEtiketi;
  final Widget child;

  const AltSayfaIskeleti({super.key, required this.baslik, required this.geriEtiketi, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Renkler.arkaPlan,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Row(
                children: [
                  YuvarlakDugme(
                    cizim: Ikonlar.geri,
                    etiket: geriEtiketi,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      baslik,
                      textAlign: TextAlign.center,
                      style: Tema.baslik(boyut: 20).copyWith(height: 1.2, letterSpacing: -0.4, color: Renkler.koyuMetin),
                    ),
                  ),
                  // Başlık tam ortada dursun diye geri butonu kadar boşluk
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(child: SingleChildScrollView(padding: const EdgeInsets.only(bottom: 24), child: child)),
          ],
        ),
      ),
    );
  }
}

// Profil sayfalarındaki etiketli metin alanı (tasarımda 54 px yükseklik, 1.5 px kenarlık).
// Hata mesajı alanın altında değil, sayfadaki durum kutusunda gösterilir; alan yalnızca kırmızı çerçevelenir.
class ProfilFormAlani extends StatelessWidget {
  final String etiket;
  final String ipucu;
  final TextEditingController controller;
  final bool hatali;
  final bool gizli;
  final Widget? sagIkon;
  final TextInputType klavye;
  final TextInputAction islem;
  final List<String> otomatikDoldurma;
  final ValueChanged<String>? degisti;

  const ProfilFormAlani({
    super.key,
    required this.etiket,
    required this.ipucu,
    required this.controller,
    this.hatali = false,
    this.gizli = false,
    this.sagIkon,
    this.klavye = TextInputType.text,
    this.islem = TextInputAction.next,
    this.otomatikDoldurma = const [],
    this.degisti,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder kenar(Color renk) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: renk, width: 1.5),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiket, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Renkler.koyuMetin)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: gizli,
          keyboardType: klavye,
          textInputAction: islem,
          autofillHints: otomatikDoldurma,
          onChanged: degisti,
          style: const TextStyle(fontSize: 16, color: Renkler.koyuMetin),
          decoration: InputDecoration(
            hintText: ipucu,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: sagIkon,
            enabledBorder: kenar(hatali ? Renkler.hata : Renkler.girisKenarlik),
            focusedBorder: kenar(hatali ? Renkler.hata : Renkler.lacivert),
          ),
        ),
      ],
    );
  }
}

// Kaydet'ten sonra hata olursa çıkan açık kırmızı kutu (başarı "Tamamlandı" penceresiyle gösterilir)
class DurumKutusu extends StatelessWidget {
  final String mesaj;
  final bool hata;

  const DurumKutusu({super.key, required this.mesaj, this.hata = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: hata ? const Color(0xFFFBEAE8) : Renkler.acikGriZemin,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          mesaj,
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            fontWeight: FontWeight.w500,
            color: hata ? Renkler.hata : Renkler.koyuMetin,
          ),
        ),
      ),
    );
  }
}

// Kaydet butonunun altındaki gri "Vazgeç"
class VazgecBaglantisi extends StatelessWidget {
  final VoidCallback onTap;

  const VazgecBaglantisi({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Renkler.griMetin,
          minimumSize: const Size(88, 44),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        child: const Text('Vazgeç'),
      ),
    );
  }
}

// Token geçersizse (401) açık sayfalar kapatılır ve oturum kapatılır; giriş ekranı açılır.
// true dönerse hata işlendi demektir, ekranda ayrıca gösterilmez.
bool oturumDustuyseCik(BuildContext context, ApiHatasi hata) {
  if (hata.durumKodu != 401) return false;
  Navigator.of(context).popUntil((sayfa) => sayfa.isFirst);
  context.read<Oturum>().cikisYap();
  return true;
}
