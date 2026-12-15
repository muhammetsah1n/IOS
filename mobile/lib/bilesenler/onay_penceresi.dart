import 'package:flutter/material.dart';

import '../tema/renkler.dart';
import '../tema/tema.dart';
import 'cizgi_ikon.dart';

// Silmeden önce ekranın ortasında açılan onay penceresi: kırmızı daire içinde çöp kutusu, başlık,
// açıklama, "Evet, sil" ve "Vazgeç". × ile, Vazgeç ile ya da dışına dokunarak kapatılırsa false döner.
// vurgu doluysa açıklamanın başında kalın yazılır (ör. silinecek kullanıcının adı).
Future<bool> silmeOnayiIste(
  BuildContext context, {
  required String baslik,
  required String aciklama,
  String? vurgu,
}) async {
  final sonuc = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x730E1424),
    builder: (_) => _OnayPenceresi(baslik: baslik, aciklama: aciklama, vurgu: vurgu),
  );
  return sonuc ?? false;
}

class _OnayPenceresi extends StatelessWidget {
  final String baslik;
  final String aciklama;
  final String? vurgu;

  const _OnayPenceresi({required this.baslik, required this.aciklama, this.vurgu});

  @override
  Widget build(BuildContext context) {
    const aciklamaStili = TextStyle(fontSize: 15, height: 1.45, color: Renkler.griMetin);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Renkler.kenarlik),
      ),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: Color(0xFFFBEAE8), shape: BoxShape.circle),
                  child: const Center(child: CizgiIkon(Ikonlar.cop, boyut: 30, renk: Renkler.hata)),
                ),
                const SizedBox(height: 12),
                Text(
                  baslik,
                  textAlign: TextAlign.center,
                  style: Tema.baslik(boyut: 22).copyWith(letterSpacing: -0.44, color: Renkler.koyuMetin),
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    children: [
                      if (vurgu != null)
                        TextSpan(
                          text: '$vurgu ',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                        ),
                      TextSpan(text: aciklama),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: aciklamaStili,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: Renkler.hata,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Evet, sil'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      foregroundColor: Renkler.griMetin,
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                    child: const Text('Vazgeç'),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: IconButton(
              tooltip: 'Kapat',
              onPressed: () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.close_rounded, size: 22, color: Renkler.griMetin),
            ),
          ),
        ],
      ),
    );
  }
}
