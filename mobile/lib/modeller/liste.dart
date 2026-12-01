import 'package:flutter/material.dart';

import '../tema/renkler.dart';

// Bir listenin tek satırı (ör. bir film ya da kitap adı)
class ListeOgesi {
  final int id;
  final int listeId;
  final String baslik;

  const ListeOgesi({required this.id, required this.listeId, required this.baslik});

  factory ListeOgesi.fromJson(Map<String, dynamic> json) {
    return ListeOgesi(id: json['id'] as int, listeId: json['liste_id'] as int, baslik: json['baslik'] as String);
  }
}

// Aylık görünümdeki liste: İzlediklerim, Okuduklarım ya da kullanıcının açtığı liste.
// Listeler aya bağlıdır; her ayın kendi listeleri vardır.
class Liste {
  final int id;
  final String ad;
  // "2026-11" biçiminde
  final String ay;
  // "#1B2A4A" biçiminde; noktalar ve × işaretleri bu renkte çizilir
  final String renk;
  // İzlediklerim ve Okuduklarım her ay vardır, silinemez
  final bool varsayilan;
  final List<ListeOgesi> ogeler;

  const Liste({
    required this.id,
    required this.ad,
    required this.ay,
    required this.renk,
    required this.varsayilan,
    required this.ogeler,
  });

  factory Liste.fromJson(Map<String, dynamic> json) {
    return Liste(
      id: json['id'] as int,
      ad: json['ad'] as String,
      ay: json['ay'] as String,
      renk: json['renk'] as String,
      varsayilan: json['varsayilan'] as bool,
      ogeler: [for (final o in json['ogeler'] as List<dynamic>) ListeOgesi.fromJson(o as Map<String, dynamic>)],
    );
  }

  Color get noktaRengi => Renkler.koddan(renk);

  Liste copyWith({List<ListeOgesi>? ogeler}) {
    return Liste(id: id, ad: ad, ay: ay, renk: renk, varsayilan: varsayilan, ogeler: ogeler ?? this.ogeler);
  }
}
