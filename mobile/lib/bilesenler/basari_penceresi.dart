import 'package:flutter/material.dart';

import '../tema/renkler.dart';
import '../tema/tema.dart';

// İşlem başarılı olunca ekranın ortasında açılan pencere: bakır daire içinde tik, "Tamamlandı" ve mesaj.
// Sağ üstteki × ile ya da pencerenin dışına dokunarak kapatılır.
Future<void> basariPenceresiGoster(BuildContext context, String mesaj) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x800E1424),
    builder: (_) => _BasariPenceresi(mesaj: mesaj),
  );
}

class _BasariPenceresi extends StatelessWidget {
  final String mesaj;

  const _BasariPenceresi({required this.mesaj});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 30),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Stack(
        children: [
          // Pencere tam genişliktedir; tik, başlık ve mesaj tam ortada durur
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: Renkler.bakir, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, size: 34, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tamamlandı',
                  textAlign: TextAlign.center,
                  style: Tema.baslik(boyut: 22).copyWith(letterSpacing: -0.44, color: Renkler.koyuMetin),
                ),
                const SizedBox(height: 10),
                Text(
                  mesaj,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.4, color: Renkler.griMetin),
                ),
              ],
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: IconButton(
              tooltip: 'Kapat',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, size: 24, color: Renkler.griMetin),
            ),
          ),
        ],
      ),
    );
  }
}
