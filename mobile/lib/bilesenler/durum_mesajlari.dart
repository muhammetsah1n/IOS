import 'package:flutter/material.dart';

import '../servisler/api_servisi.dart';
import '../tema/renkler.dart';

// Boş liste durumlarında gösterilen ortalanmış mesaj (ör. "Bugün için plan yok.")
class BilgiMesaji extends StatelessWidget {
  final IconData ikon;
  final String mesaj;
  final Widget? buton;

  const BilgiMesaji({super.key, required this.ikon, required this.mesaj, this.buton});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(ikon, size: 40, color: Renkler.kenarlik),
          const SizedBox(height: 10),
          Text(
            mesaj,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Renkler.griMetin),
          ),
          // buton null ise listeye eklenmez
          ?buton,
        ],
      ),
    );
  }
}

// Bir bölüm yüklenemeyince gösterilir: hata mesajı ve "Tekrar dene" butonu.
// Plan, yapılacak, alışkanlık, not, liste ve kullanıcı listelerinde aynı görünüm kullanılır.
class HataMesaji extends StatelessWidget {
  final String mesaj;
  final VoidCallback tekrarDene;

  const HataMesaji({super.key, required this.mesaj, required this.tekrarDene});

  @override
  Widget build(BuildContext context) {
    return BilgiMesaji(
      ikon: Icons.cloud_off_rounded,
      mesaj: mesaj,
      buton: TextButton(onPressed: tekrarDene, child: const Text('Tekrar dene')),
    );
  }
}

// Sunucuya ulaşılamadığında sayfaların üstünde görünen şerit.
// "Tekrar dene" sunucuyu yoklar; bağlantı gelince şerit kendiliğinden kaybolur.
class BaglantiSeridi extends StatefulWidget {
  const BaglantiSeridi({super.key});

  @override
  State<BaglantiSeridi> createState() => _BaglantiSeridiState();
}

class _BaglantiSeridiState extends State<BaglantiSeridi> {
  bool _deneniyor = false;

  Future<void> _tekrarDene() async {
    setState(() => _deneniyor = true);
    final baglandi = await ApiServisi.baglantiyiDene();
    if (!mounted) return;
    setState(() => _deneniyor = false);
    if (!baglandi) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Sunucuya hâlâ ulaşılamıyor.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ApiServisi.baglanti,
      builder: (context, baglanti, _) => AnimatedSize(
        duration: const Duration(milliseconds: 220),
        alignment: Alignment.topCenter,
        child: baglanti
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                    decoration: BoxDecoration(
                      color: Renkler.arkaPlan,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE9C4C0)),
                      boxShadow: const [BoxShadow(color: Color(0x0D0E1424), blurRadius: 30, offset: Offset(0, 10))],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(color: Color(0xFFFBEAE8), shape: BoxShape.circle),
                          child: const Icon(Icons.cloud_off_rounded, size: 20, color: Renkler.hata),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Bağlantı yok',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Renkler.koyuMetin),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Sunucuya ulaşılamıyor. Yaptığın değişiklikler kaydedilmemiş olabilir.',
                                style: TextStyle(fontSize: 12, height: 1.3, color: Renkler.griMetin),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 44,
                          child: TextButton(
                            onPressed: _deneniyor ? null : _tekrarDene,
                            child: _deneniyor
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Renkler.lacivert),
                                  )
                                : const Text('Tekrar dene'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
