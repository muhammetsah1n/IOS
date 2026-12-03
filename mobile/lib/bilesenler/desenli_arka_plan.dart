import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tema/renkler.dart';

// Ekranın arkasındaki soluk çizgi-ikon deseni: aşağıda belirgin, yukarı doğru kaybolur.
// Desen sayfanın (Scaffold'un) dışında, ekran boyutunda çizilir; klavye açılıp sayfa küçülse de
// desen yerinden oynamaz ve ölçeği değişmez.
class DesenliArkaPlan extends StatelessWidget {
  final String desen;
  final Widget child;

  const DesenliArkaPlan({super.key, required this.desen, required this.child});

  @override
  Widget build(BuildContext context) {
    final ekran = MediaQuery.sizeOf(context);

    return ColoredBox(
      color: Renkler.arkaPlan,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: ekran.width,
            height: ekran.height,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.9,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (alan) => const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xF2000000), Color(0x99000000), Color(0x2E000000), Color(0x00000000)],
                    stops: [0, 0.22, 0.5, 0.78],
                  ).createShader(alan),
                  child: SvgPicture.asset(desen, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
