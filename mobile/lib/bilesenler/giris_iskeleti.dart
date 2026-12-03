import 'package:flutter/material.dart';

import 'desenli_arka_plan.dart';

// Giriş, Kayıt ol ve şifre ekranlarının ortak düzeni:
// altta silikleşen çizim deseni ve ortada kaydırılabilir içerik.
// Klavye açılınca yalnızca içerik kayar; arkadaki desen yerinde kalır.
class GirisIskeleti extends StatelessWidget {
  final String arkaPlan;
  final Widget child;

  const GirisIskeleti({super.key, required this.arkaPlan, required this.child});

  @override
  Widget build(BuildContext context) {
    return DesenliArkaPlan(
      desen: arkaPlan,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, olcu) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 40),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: olcu.maxHeight - 80),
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
        ),
      ),
    );
  }
}
