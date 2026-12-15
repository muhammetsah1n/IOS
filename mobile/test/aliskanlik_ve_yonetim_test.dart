import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quick_tick/bilesenler/emoji_alani.dart';
import 'package:quick_tick/bilesenler/genel_ekleme.dart';
import 'package:quick_tick/bilesenler/gun_karti.dart';
import 'package:quick_tick/ekranlar/aliskanliklar_sayfasi.dart';
import 'package:quick_tick/ekranlar/ana_iskelet.dart';
import 'package:quick_tick/servisler/aliskanlik_deposu.dart';
import 'package:quick_tick/servisler/api_servisi.dart';
import 'package:quick_tick/servisler/gorev_deposu.dart';
import 'package:quick_tick/servisler/not_deposu.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:quick_tick/servisler/plan_deposu.dart';
import 'package:quick_tick/yardimcilar/tarih.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 8. hafta: alışkanlık ve yönetim uç noktalarını taklit eden sahte sunucu
class SahteSunucu {
  final List<Map<String, dynamic>> aliskanliklar = [];
  // Günlük miktarlar: "id|2026-11-11" → miktar
  final Map<String, int> miktarlar = {};
  final List<Map<String, dynamic>> kullanicilar = [];
  final List<String> istekler = [];
  Map<String, dynamic>? sonGovde;
  // Doluysa miktar kaydı bu hatayla reddedilir
  int? miktarHatasi;
  // Doluysa yönetim istekleri 403 döner (kullanıcının rolü düşürülmüş)
  bool yetkiYok = false;
  // Doluysa miktar istekleri bu tamamlanana kadar bekletilir
  Completer<void>? miktarKilidi;
  int _sonId = 100;

  Map<String, dynamic> aliskanlikEkle(String emoji, String ad, int hedef, {String birim = ''}) {
    final a = {
      'id': ++_sonId,
      'emoji': emoji,
      'ad': ad,
      'hedef': hedef,
      'birim': birim,
      'olusturma_tarihi': '2026-12-01',
    };
    aliskanliklar.add(a);
    return a;
  }

  Map<String, dynamic> kullaniciEkle(int id, String ad, String ePosta, {String rol = 'kullanici', String? kAdi}) {
    final k = {
      'id': id,
      'ad': ad,
      'kullanici_adi': kAdi,
      'e_posta': ePosta,
      'rol': rol,
      'profil_foto': null,
      'kapak_foto': null,
    };
    kullanicilar.add(k);
    return k;
  }

  MockClient get istemci => MockClient((istek) async {
    final yol = istek.url.path;
    istekler.add('${istek.method} $yol');
    final govde = istek.body.isEmpty ? <String, dynamic>{} : jsonDecode(istek.body) as Map<String, dynamic>;

    if (yol == '/auth/giris') {
      return _json({'access_token': 't', 'token_type': 'bearer', 'kullanici': kullanicilar.first});
    }
    if (yol == '/auth/ben') return _json(kullanicilar.first);

    // Alışkanlıklar
    if (yol == '/aliskanliklar' && istek.method == 'GET') return _json(aliskanliklar);
    if (yol == '/aliskanliklar' && istek.method == 'POST') {
      sonGovde = govde;
      return _json(aliskanlikEkle(govde['emoji'], govde['ad'], govde['hedef'], birim: govde['birim']), 201);
    }
    if (yol.startsWith('/aliskanliklar/')) {
      final id = int.parse(yol.split('/').last);
      final i = aliskanliklar.indexWhere((a) => a['id'] == id);
      if (istek.method == 'PUT') {
        sonGovde = govde;
        aliskanliklar[i] = {...aliskanliklar[i], ...govde};
        return _json(aliskanliklar[i]);
      }
      aliskanliklar.removeAt(i);
      return http.Response('', 204);
    }
    if (yol == '/aliskanlik-kayitlari') {
      final bas = istek.url.queryParameters['baslangic']!;
      final bit = istek.url.queryParameters['bitis']!;
      return _json([
        for (final e in miktarlar.entries)
          if (e.key.split('|')[1].compareTo(bas) >= 0 && e.key.split('|')[1].compareTo(bit) <= 0)
            {'aliskanlik_id': int.parse(e.key.split('|')[0]), 'tarih': e.key.split('|')[1], 'miktar': e.value},
      ]);
    }
    if (yol.startsWith('/aliskanlik-kayitlari/')) {
      await miktarKilidi?.future;
      if (miktarHatasi != null) return _json({'detail': 'Sunucu hatası.'}, miktarHatasi!);
      final parca = yol.split('/');
      final miktar = govde['miktar'] as int;
      sonGovde = govde;
      miktarlar['${parca[2]}|${parca[3]}'] = miktar;
      return _json({'aliskanlik_id': int.parse(parca[2]), 'tarih': parca[3], 'miktar': miktar});
    }

    // Yönetim
    if (yol.startsWith('/yonetim/kullanicilar')) {
      if (yetkiYok) return _json({'detail': 'Bu işlem için yönetici yetkisi gerekir.'}, 403);
      if (istek.method == 'GET') return _json(kullanicilar);
      final id = int.parse(yol.split('/')[3]);
      final i = kullanicilar.indexWhere((k) => k['id'] == id);
      if (istek.method == 'PATCH') {
        kullanicilar[i] = {...kullanicilar[i], 'rol': govde['rol']};
        return _json(kullanicilar[i]);
      }
      kullanicilar.removeAt(i);
      return http.Response('', 204);
    }

    // Gün sayfasının diğer istekleri (planlar, görevler, not, listeler): boş
    if (yol == '/gunluk-notlar') return _json(null);
    return _json([]);
  });

  static http.Response _json(Object? veri, [int kod = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(veri)), kod, headers: {'content-type': 'application/json'});
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  void ekranBoyutu(WidgetTester tester, {double yukseklik = 844}) {
    tester.view.physicalSize = Size(390 * 3, yukseklik * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  final bugun = Tarih.gunEkle(DateTime.now(), 0);
  final bugunMetin = Tarih.apiBicimi(bugun);

  Widget saglayicilarla(AliskanlikDeposu depo, Widget cocuk) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => PlanDeposu(token: 't', oturumDustu: () {}),
        ),
        ChangeNotifierProvider(
          create: (_) => GorevDeposu(token: 't', oturumDustu: () {}),
        ),
        ChangeNotifierProvider(
          create: (_) => NotDeposu(token: 't', oturumDustu: () {}),
        ),
        ChangeNotifierProvider.value(value: depo),
      ],
      child: MaterialApp(home: Scaffold(body: cocuk)),
    );
  }

  // ---------- Gün kartındaki Alışkanlıklar bölümü ----------

  testWidgets('gün kartı: alışkanlıklar o günün miktarıyla görünür, + / − ve sayı yazınca kaydedilir', (tester) async {
    ekranBoyutu(tester, yukseklik: 1600);
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, birim: 'bardak');
    sunucu.aliskanlikEkle('📖', 'Kitap okudum', 20, birim: 'sayfa');
    sunucu.miktarlar['${su['id']}|$bugunMetin'] = 5;

    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(saglayicilarla(depo, GunKarti(gun: bugun)));
      await tester.pumpAndSettle();

      expect(find.text('Alışkanlıklar'), findsOneWidget);
      expect(find.text('Su içtim'), findsOneWidget);
      expect(find.text('/ 8 bardak'), findsOneWidget);
      expect(find.text('/ 20 sayfa'), findsOneWidget);
      expect(find.widgetWithText(TextField, '5'), findsOneWidget);
      // Gün kartında alışkanlık kalemi yok (düzenleme Alışkanlıklar sekmesinde)
      expect(find.byTooltip('Alışkanlıkları düzenle'), findsNothing);

      // + : 5 → 6
      await tester.tap(find.byTooltip('Artır').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '6'), findsOneWidget);
      expect(sunucu.miktarlar['${su['id']}|$bugunMetin'], 6);

      // Kitapta miktar 0: − pasif
      await tester.tap(find.byTooltip('Azalt').last);
      await tester.pumpAndSettle();
      expect(depo.miktar(su['id'] + 1, bugun), 0);

      // Sayı yazıp klavyede Bitti
      await tester.enterText(find.widgetWithText(TextField, '6'), '8');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sunucu.miktarlar['${su['id']}|$bugunMetin'], 8);
      expect(sunucu.sonGovde, {'miktar': 8});
    }, () => sunucu.istemci);
  });

  testWidgets('gün kartı: alışkanlık yoksa bilgi mesajı görünür', (tester) async {
    ekranBoyutu(tester, yukseklik: 1600);
    final sunucu = SahteSunucu();
    await http.runWithClient(() async {
      await tester.pumpWidget(saglayicilarla(AliskanlikDeposu(token: 't', oturumDustu: () {}), GunKarti(gun: bugun)));
      await tester.pumpAndSettle();
      expect(find.text('Henüz alışkanlık yok. Alışkanlıklar sayfasından ya da + ile ekleyebilirsin.'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  // ---------- Depo ----------

  test('depo: art arda basılan + istekleri sırayla gider, en son değer kaydedilir', () async {
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su', 8);
    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await depo.yukle();
      sunucu.miktarKilidi = Completer();
      final ilk = depo.miktarAyarla(su['id'], bugun, 1);
      await depo.miktarAyarla(su['id'], bugun, 2);
      await depo.miktarAyarla(su['id'], bugun, 3);
      // İlk istek bitmeden ekranda son değer görünür
      expect(depo.miktar(su['id'], bugun), 3);
      sunucu.miktarKilidi!.complete();
      await ilk;
      expect(sunucu.miktarlar['${su['id']}|$bugunMetin'], 3);
      // 1 ve en son değer (3) gönderildi; aradaki 2 atlandı
      expect(sunucu.istekler.where((i) => i.startsWith('PUT /aliskanlik-kayitlari')).length, 2);
    }, () => sunucu.istemci);
  });

  test('depo: miktar kaydedilemezse eski değere dönülür', () async {
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su', 8);
    sunucu.miktarlar['${su['id']}|$bugunMetin'] = 4;
    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await depo.yukle();
      await depo.gunleriYukle(bugun, bugun);
      sunucu.miktarHatasi = 500;
      await expectLater(depo.miktarAyarla(su['id'], bugun, 5), throwsA(isA<ApiHatasi>()));
      expect(depo.miktar(su['id'], bugun), 4);
    }, () => sunucu.istemci);
  });

  test('tek emoji biçimleyici: yeni yazılan emoji eskisinin yerine geçer', () {
    const b = TekEmojiBicimleyici();
    TextEditingValue yaz(String metin) => b.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: metin,
        selection: TextSelection.collapsed(offset: metin.length),
      ),
    );
    expect(yaz('⭐💧').text, '💧');
    expect(yaz('👍🏽').text, '👍🏽');
    expect(yaz('🇹🇷').text, '🇹🇷');
    expect(yaz('').text, '');
    // SwiftKey emojiyi boşluklarla ekler
    expect(yaz(' 🤗 ').text, '🤗');
    expect(yaz('   ').text, '');
  });

  // ---------- Alışkanlıklar sekmesi ----------

  testWidgets('alışkanlıklar sekmesi: bugünün miktarı ve haftalık görünüm', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, birim: 'bardak');
    final pazartesi = Tarih.haftaBasi(bugun);
    sunucu.miktarlar['${su['id']}|$bugunMetin'] = 3;
    // Haftanın başka bir günü (bugün pazartesi değilse pazartesi; pazartesiyse veri yalnız bugünde)
    if (bugun.weekday != 1) sunucu.miktarlar['${su['id']}|${Tarih.apiBicimi(pazartesi)}'] = 8;

    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(saglayicilarla(depo, const AliskanliklarSayfasi()));
      await tester.pumpAndSettle();

      expect(find.text('Bugün · ${bugun.day} ${Tarih.ayAdi(bugun)} ${bugun.year}'), findsOneWidget);
      expect(find.text('Su içtim'), findsOneWidget);
      expect(find.widgetWithText(TextField, '3'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Su içtim haftalık görünüm')), findsOneWidget);
      // Gelecek günlerde "–"
      expect(find.text('–'), findsNWidgets(7 - bugun.weekday));
      if (bugun.weekday != 1) expect(find.text('8'), findsOneWidget);
      // Haftalık görünüm yalnızca bu haftayı ister
      expect(sunucu.istekler, contains('GET /aliskanlik-kayitlari'));
    }, () => sunucu.istemci);
  });

  testWidgets('alışkanlıklar sekmesi: düzenleme modunda ad, hedef ve birim değişir; ekle ve sil', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, birim: 'bardak');

    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(saglayicilarla(depo, const AliskanliklarSayfasi()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Alışkanlıkları düzenle'));
      await tester.pumpAndSettle();
      expect(find.text('Bitti'), findsOneWidget);
      expect(find.text('Alışkanlık ekle'), findsOneWidget);
      expect(find.text('Hedef'), findsOneWidget);

      // Ad: boş bırakılırsa eski ad geri gelir
      await tester.enterText(find.widgetWithText(TextField, 'Su içtim'), '  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Alışkanlık adı boş olamaz.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Su içtim'), findsOneWidget);
      expect(sunucu.sonGovde, isNull);

      // Ad ve hedef değişir
      await tester.enterText(find.widgetWithText(TextField, 'Su içtim'), 'Su');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sunucu.aliskanliklar.single['ad'], 'Su');
      await tester.enterText(find.widgetWithText(TextField, '8'), '10');
      // Hedef alanından çıkmadan Bitti'ye basılır: değişiklik yine kaydedilir
      await tester.tap(find.text('Bitti'));
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, {'emoji': '💧', 'ad': 'Su', 'hedef': 10, 'birim': 'bardak'});
      expect(find.text('/ 10 bardak'), findsOneWidget);

      // Yeni alışkanlık eklenir
      await tester.tap(find.byTooltip('Alışkanlıkları düzenle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alışkanlık ekle'));
      await tester.pumpAndSettle();
      expect(sunucu.aliskanliklar.length, 2);
      expect(find.widgetWithText(TextField, 'Yeni alışkanlık'), findsOneWidget);

      // Sil: önce onay; Vazgeç silmez, Evet, sil siler
      await tester.tap(find.byTooltip('Alışkanlığı sil').first);
      await tester.pumpAndSettle();
      expect(find.text('Alışkanlık silinsin mi?'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(sunucu.aliskanliklar.length, 2);
      await tester.tap(find.byTooltip('Alışkanlığı sil').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evet, sil'));
      await tester.pumpAndSettle();
      expect(sunucu.aliskanliklar.map((a) => a['ad']), ['Yeni alışkanlık']);
      expect(sunucu.istekler, contains('DELETE /aliskanliklar/${su['id']}'));

      // Hepsi silinince Bitti'den sonra boş durum mesajı
      await tester.tap(find.byTooltip('Alışkanlığı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evet, sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bitti'));
      await tester.pumpAndSettle();
      expect(find.text('Henüz alışkanlık yok. Kalem simgesine basıp ekleyebilirsin.'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  // ---------- Genel ekleme: Alışkanlık formu ----------

  testWidgets('genel ekleme: alışkanlık formu doğrulanır ve gönderilir', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    final gun = DateTime(2026, 12, 15);
    DateTime? eklenenGun;

    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(saglayicilarla(depo, GenelEkleme(baslangicGunu: gun, eklendi: (g) => eklenenGun = g)));
      await tester.tap(find.text('Alışkanlık'));
      await tester.pumpAndSettle();
      expect(find.text('Alışkanlık adı'), findsOneWidget);
      expect(find.widgetWithText(TextField, '⭐'), findsOneWidget);
      expect(find.widgetWithText(TextField, '10'), findsOneWidget);

      // Ad yokken Ekle çalışmaz
      await tester.tap(find.text('Ekle'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, isNull);

      await tester.enterText(find.widgetWithText(TextField, 'Örn. Su içtim'), ' Su içtim ');
      // Hedef 0 geçersiz
      await tester.enterText(find.widgetWithText(TextField, '10'), '0');
      await tester.pump();
      expect(find.text('Hedef en az 1 olmalı.'), findsOneWidget);
      await tester.tap(find.text('Ekle'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, isNull);

      await tester.enterText(find.widgetWithText(TextField, '0'), '8');
      await tester.enterText(find.widgetWithText(TextField, '⭐'), '⭐💧');
      await tester.enterText(find.widgetWithText(TextField, 'sayfa, bardak, dk...'), 'bardak');
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      // Eklenince pencereyi çağıran kapatır; burada gönderiliyor göstergesi döndüğü için pumpAndSettle beklenmez
      await tester.pump();
      await tester.pump();

      expect(sunucu.sonGovde, {'emoji': '💧', 'ad': 'Su içtim', 'hedef': 8, 'birim': 'bardak'});
      expect(depo.aliskanliklar!.single.ad, 'Su içtim');
      expect(eklenenGun, gun);
    }, () => sunucu.istemci);
  });

  // ---------- Yönetim ----------

  Future<SahteSunucu> profileGir(WidgetTester tester, {required String rol}) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    sunucu.kullaniciEkle(1, 'Muhammet', 'm@ornek.com', rol: rol);
    sunucu.kullaniciEkle(2, 'Şahnur Çöğür', 'sahnur@ornek.com', rol: 'admin');
    sunucu.kullaniciEkle(3, 'Elif Yıldız', 'elif@ornek.com');
    return sunucu;
  }

  testWidgets('profil: Yönetim Paneli satırı yalnızca yöneticide görünür', (tester) async {
    final sunucu = await profileGir(tester, rol: 'kullanici');
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 'm@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: oturum,
          child: const MaterialApp(home: AnaIskelet()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Kullanıcı Bilgileri'), findsOneWidget);
      expect(find.text('Yönetim Paneli'), findsNothing);
    }, () => sunucu.istemci);
  });

  testWidgets('yönetim: liste, arama, rol değiştirme ve silme', (tester) async {
    final sunucu = await profileGir(tester, rol: 'admin');
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 'm@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: oturum,
          child: const MaterialApp(home: AnaIskelet()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yönetim Paneli'));
      await tester.pumpAndSettle();

      expect(find.text('Yönetim'), findsOneWidget);
      expect(find.text('Muhammet (sen)'), findsOneWidget);
      expect(find.text('Elif Yıldız'), findsOneWidget);
      // Baş harfler
      expect(find.text('ŞÇ'), findsOneWidget);
      expect(find.text('EY'), findsOneWidget);
      // Kendi kartında buton yok: 2 kullanıcı için 2 rol butonu
      expect(find.byTooltip('Kullanıcıyı sil'), findsNWidgets(2));
      expect(find.text('Kullanıcı yap'), findsOneWidget);
      expect(find.text('Yönetici yap'), findsOneWidget);

      // Arama (Türkçe büyük harf)
      await tester.enterText(find.widgetWithText(TextField, 'Ad veya e-posta ara'), 'ŞAHNUR');
      await tester.pump();
      expect(find.text('Elif Yıldız'), findsNothing);
      expect(find.text('Şahnur Çöğür'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'ŞAHNUR'), 'yok');
      await tester.pump();
      expect(find.text('Kullanıcı bulunamadı.'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'yok'), '');
      await tester.pump();

      // Elif'i yönetici yap
      await tester.tap(find.text('Yönetici yap'));
      await tester.pumpAndSettle();
      expect(sunucu.kullanicilar.firstWhere((k) => k['id'] == 3)['rol'], 'admin');
      expect(find.text('Elif Yıldız artık yönetici.'), findsOneWidget);
      expect(find.text('Yönetici yap'), findsNothing);

      // Şahnur'u sil: onay penceresi
      await tester.tap(find.byTooltip('Kullanıcıyı sil').first);
      await tester.pumpAndSettle();
      expect(find.text('Kullanıcı silinsin mi?'), findsOneWidget);
      await tester.tap(find.text('Evet, sil'));
      await tester.pumpAndSettle();
      expect(sunucu.kullanicilar.map((k) => k['id']), [1, 3]);
      expect(find.text('Şahnur Çöğür'), findsNothing);
      expect(find.text('Şahnur Çöğür silindi.'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  testWidgets('yönetim: rolü düşürülen kullanıcı 403 alınca ekran kapanır ve satır kaybolur', (tester) async {
    final sunucu = await profileGir(tester, rol: 'admin');
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 'm@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: oturum,
          child: const MaterialApp(home: AnaIskelet()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      // Başka bir yönetici bu arada rolünü düşürdü
      sunucu.yetkiYok = true;
      sunucu.kullanicilar[0] = {...sunucu.kullanicilar[0], 'rol': 'kullanici'};
      await tester.tap(find.text('Yönetim Paneli'));
      await tester.pumpAndSettle();

      expect(find.text('Ad veya e-posta ara'), findsNothing);
      expect(find.text('Bu işlem için yönetici yetkisi gerekir.'), findsOneWidget);
      expect(find.text('Yönetim Paneli'), findsNothing);
      expect(oturum.kullanici!.yoneticiMi, isFalse);
    }, () => sunucu.istemci);
  });

  testWidgets('alt menü: Alışkanlıklar sekmesi açılır', (tester) async {
    final sunucu = await profileGir(tester, rol: 'kullanici');
    sunucu.aliskanlikEkle('🚶', 'Yürüyüş', 30, birim: 'dk');
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 'm@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: oturum,
          child: const MaterialApp(home: AnaIskelet()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alışkanlıklar').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Alışkanlıkları düzenle'), findsOneWidget);
      expect(find.text('/ 30 dk'), findsWidgets);
    }, () => sunucu.istemci);
  });
}
