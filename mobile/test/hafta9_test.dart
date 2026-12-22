import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quick_tick/bilesenler/aliskanlik_ayrintisi.dart';
import 'package:quick_tick/bilesenler/durum_mesajlari.dart';
import 'package:quick_tick/bilesenler/genel_ekleme.dart';
import 'package:quick_tick/ekranlar/aliskanliklar_sayfasi.dart';
import 'package:quick_tick/ekranlar/ana_iskelet.dart';
import 'package:quick_tick/ekranlar/giris_ekrani.dart';
import 'package:quick_tick/main.dart';
import 'package:quick_tick/servisler/aliskanlik_deposu.dart';
import 'package:quick_tick/servisler/api_servisi.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:quick_tick/yardimcilar/emoji_rengi.dart';
import 'package:quick_tick/yardimcilar/tarih.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 9. hafta: aylık alışkanlık görünümü, bağlantı hataları ve farklı ekran boyutları
class SahteSunucu {
  final List<Map<String, dynamic>> aliskanliklar = [];
  final Map<String, int> miktarlar = {};
  // "id|2026-12" → istatistik (yoksa hepsi 0)
  final Map<String, Map<String, int>> istatistikler = {};
  final List<Map<String, dynamic>> planlar = [];
  // İstekler sorgu parametreleriyle birlikte: "GET /aliskanliklar/101/aylik?ay=2026-12"
  final List<String> istekler = [];
  // true ise sunucu kapalıymış gibi bağlantı hatası verir
  bool kapali = false;
  int _sonId = 100;

  Map<String, dynamic> aliskanlikEkle(
    String emoji,
    String ad,
    int hedef, {
    String birim = '',
    required String eklenme,
  }) {
    final a = {'id': ++_sonId, 'emoji': emoji, 'ad': ad, 'hedef': hedef, 'birim': birim, 'olusturma_tarihi': eklenme};
    aliskanliklar.add(a);
    return a;
  }

  static const kullanici = {
    'id': 1,
    'ad': 'Muhammet',
    'kullanici_adi': null,
    'e_posta': 'm@ornek.com',
    'rol': 'admin',
    'profil_foto': null,
    'kapak_foto': null,
  };

  MockClient get istemci => MockClient((istek) async {
    if (kapali) throw http.ClientException('Connection refused');
    final yol = istek.url.path;
    istekler.add('${istek.method} $yol${istek.url.hasQuery ? '?${istek.url.query}' : ''}');

    if (yol == '/') return _json({'mesaj': 'çalışıyor'});
    if (yol == '/auth/giris') return _json({'access_token': 't', 'token_type': 'bearer', 'kullanici': kullanici});
    if (yol == '/auth/ben') return _json(kullanici);
    if (yol == '/aliskanliklar') return _json(aliskanliklar);
    if (yol.startsWith('/aliskanliklar/') && yol.endsWith('/aylik')) {
      final id = int.parse(yol.split('/')[2]);
      final ay = istek.url.queryParameters['ay']!;
      final ilk = DateTime.parse('$ay-01');
      final bugun = Tarih.gunEkle(DateTime.now(), 0);
      return _json({
        'aliskanlik_id': id,
        'ay': ay,
        'hedef': 8,
        'gunler': [
          for (var g = 1; g <= Tarih.aydakiGunSayisi(ilk); g++)
            {
              'tarih': Tarih.apiBicimi(DateTime(ilk.year, ilk.month, g)),
              'miktar': miktarlar['$id|${Tarih.apiBicimi(DateTime(ilk.year, ilk.month, g))}'] ?? 0,
              'sayildi': !DateTime(ilk.year, ilk.month, g).isAfter(bugun),
            },
        ],
        'istatistik': {
          'sayilan_gun': 0,
          'hedef_tuttu': 0,
          'gunluk_ortalama': 0,
          'en_uzun_seri': 0,
          ...?istatistikler['$id|$ay'],
        },
      });
    }
    if (yol == '/aliskanlik-kayitlari') return _json([]);
    if (yol.startsWith('/aliskanlik-kayitlari/')) {
      final parca = yol.split('/');
      final miktar = (jsonDecode(istek.body) as Map<String, dynamic>)['miktar'] as int;
      miktarlar['${parca[2]}|${parca[3]}'] = miktar;
      return _json({'aliskanlik_id': int.parse(parca[2]), 'tarih': parca[3], 'miktar': miktar});
    }
    if (yol == '/plans') return _json(planlar);
    if (yol == '/plans/aylik') return _json(planlar);
    if (yol == '/gunluk-notlar') return _json(null);
    return _json([]);
  });

  static http.Response _json(Object? veri, [int kod = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(veri)), kod, headers: {'content-type': 'application/json'});
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiServisi.baglanti.value = true;
  });

  void ekranBoyutu(WidgetTester tester, {double genislik = 390, double yukseklik = 844}) {
    tester.view.physicalSize = Size(genislik * 3, yukseklik * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  final bugun = Tarih.gunEkle(DateTime.now(), 0);
  final buAy = Tarih.ayAnahtari(bugun);
  final gecenAy = DateTime(bugun.year, bugun.month - 1);

  Future<Oturum> girisYap() async {
    final oturum = Oturum();
    await oturum.girisYap(ePosta: 'm@ornek.com', sifre: 'x', beniHatirla: false);
    return oturum;
  }

  Widget uygulama(Oturum oturum, {double yaziOlcegi = 1}) {
    return ChangeNotifierProvider.value(
      value: oturum,
      child: MaterialApp(
        builder: (context, cocuk) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(yaziOlcegi)),
          child: cocuk!,
        ),
        home: const AnaIskelet(),
      ),
    );
  }

  // ---------- Alışkanlıkların aylık görünümü ve istatistikleri ----------

  testWidgets('alışkanlıklar: ok ile ayrıntı açılır; istatistikler, takvim ve ay değiştirme', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, birim: 'bardak', eklenme: Tarih.apiBicimi(gecenAy));
    sunucu.aliskanlikEkle('📖', 'Kitap okudum', 20, eklenme: Tarih.apiBicimi(gecenAy));
    sunucu.istatistikler['${su['id']}|$buAy'] = {'sayilan_gun': 22, 'hedef_tuttu': 6, 'en_uzun_seri': 3};
    sunucu.miktarlar['${su['id']}|${Tarih.apiBicimi(DateTime(bugun.year, bugun.month, 1))}'] = 8;

    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: depo,
          child: const MaterialApp(home: Scaffold(body: AliskanliklarSayfasi())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kitap okudum'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Su içtim ayrıntısını aç/kapat'));
      await tester.pumpAndSettle();

      // Yalnızca açılan kart görünür
      expect(find.text('Kitap okudum'), findsNothing);
      expect(find.text('Aylık · ${Tarih.ayYil(bugun)}'), findsOneWidget);
      expect(sunucu.istekler, contains('GET /aliskanliklar/${su['id']}/aylik?ay=$buAy'));
      expect(find.text('6/22'), findsOneWidget);
      expect(find.text('3 gün'), findsOneWidget);
      expect(find.text('0 / 8 bardak'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Su içtim aylık görünüm')), findsOneWidget);
      expect(find.text('Hedef tamam'), findsOneWidget);
      // Ayın 1'inde hedef tuttu (8), gelecek günlerin miktarı yazmaz
      expect(find.bySemanticsLabel('1 ${Tarih.ayAdi(bugun)}: 8'), findsOneWidget);

      // Gelecek aya gidilmez; önceki aya (eklendiği ay) gidilir, daha öncesine gidilmez
      await tester.tap(find.byTooltip('Sonraki ay'));
      await tester.pumpAndSettle();
      expect(find.text('Aylık · ${Tarih.ayYil(bugun)}'), findsOneWidget);
      await tester.tap(find.byTooltip('Önceki ay'));
      await tester.pumpAndSettle();
      expect(find.text('Aylık · ${Tarih.ayYil(gecenAy)}'), findsOneWidget);
      expect(sunucu.istekler, contains('GET /aliskanliklar/${su['id']}/aylik?ay=${Tarih.ayAnahtari(gecenAy)}'));
      expect(find.text('0/0'), findsOneWidget);
      await tester.tap(find.byTooltip('Önceki ay'));
      await tester.pumpAndSettle();
      expect(find.text('Aylık · ${Tarih.ayYil(gecenAy)}'), findsOneWidget);

      // Ok tekrar basılınca kart kapanır, bütün alışkanlıklar görünür
      await tester.tap(find.bySemanticsLabel('Su içtim ayrıntısını aç/kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Kitap okudum'), findsOneWidget);
      expect(find.textContaining('Aylık ·'), findsNothing);
    }, () => sunucu.istemci);
  });

  test('alışkanlık deposu: miktar değişince açık ayın istatistikleri yeniden istenir', () async {
    final sunucu = SahteSunucu();
    final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, eklenme: Tarih.apiBicimi(gecenAy));
    await http.runWithClient(() async {
      final depo = AliskanlikDeposu(token: 't', oturumDustu: () {});
      await depo.aylikYukle(su['id'] as int, buAy);
      expect(depo.aylik(su['id'] as int, buAy)!.gunler.length, Tarih.aydakiGunSayisi(bugun));
      final once = sunucu.istekler.where((i) => i.contains('/aylik')).length;

      await depo.miktarAyarla(su['id'] as int, bugun, 5);
      await Future<void>.delayed(Duration.zero);
      expect(sunucu.istekler.where((i) => i.contains('/aylik')).length, once + 1);
      // Yeni miktar istatistik gelmeden önce de bilinir
      expect(depo.bilinenMiktar(su['id'] as int, bugun), 5);
      depo.dispose();
    }, () => sunucu.istemci);
  });

  test('istatistik metinleri ve emoji rengi', () {
    expect(AliskanlikAyrintisi.ortalamaMetni(2.7), '2,7');
    expect(AliskanlikAyrintisi.ortalamaMetni(3), '3');
    expect(AliskanlikAyrintisi.ortalamaMetni(0), '0');

    // Mavi pikseller çoğunlukta: baskın renk mavi
    final pikseller = [
      for (var i = 0; i < 30; i++) ...[30, 120, 230, 255],
      for (var i = 0; i < 10; i++) ...[230, 40, 40, 255],
      // Saydam ve gri pikseller sayılmaz
      for (var i = 0; i < 50; i++) ...[128, 128, 128, 255],
      for (var i = 0; i < 50; i++) ...[0, 0, 255, 0],
    ];
    final renk = EmojiRengi.baskinRenk(pikseller)!;
    expect((renk.b * 255).round(), 230);
    expect(
      EmojiRengi.baskinRenk([
        for (var i = 0; i < 10; i++) ...[90, 90, 90, 255],
      ]),
      isNull,
    );
    expect(EmojiRengi.yaziRengi(const Color(0xFFFFFFFF)), isNot(const Color(0xFFFFFFFF)));
    expect(EmojiRengi.yaziRengi(const Color(0xFF1B2A4A)), const Color(0xFFFFFFFF));
  });

  // ---------- Hata durumları ----------

  testWidgets('bağlantı: sunucuya ulaşılamayınca şerit ve "Tekrar dene"; bağlantı gelince bölümler yüklenir', (
    tester,
  ) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();
    await http.runWithClient(() async {
      final oturum = await girisYap();
      sunucu.kapali = true;
      await tester.pumpWidget(uygulama(oturum));
      await tester.pumpAndSettle();

      expect(find.text('Bağlantı yok'), findsOneWidget);
      expect(find.text('Sunucuya bağlanılamadı. İnternet bağlantını kontrol et.'), findsWidgets);

      // Sunucu hâlâ kapalıyken şerit kalır
      final seritteki = find.descendant(of: find.byType(BaglantiSeridi), matching: find.text('Tekrar dene'));
      await tester.tap(seritteki);
      await tester.pumpAndSettle();
      expect(find.text('Bağlantı yok'), findsOneWidget);
      expect(find.text('Sunucuya hâlâ ulaşılamıyor.'), findsOneWidget);

      // Sunucu açılınca şerit kaybolur, hatalı bölümler kendiliğinden yeniden istenir
      sunucu.kapali = false;
      await tester.tap(seritteki);
      await tester.pumpAndSettle();
      expect(find.text('Bağlantı yok'), findsNothing);
      expect(find.text('Sunucuya bağlanılamadı. İnternet bağlantını kontrol et.'), findsNothing);
      expect(find.text('Bugün için plan yok.'), findsOneWidget);
      expect(sunucu.istekler, contains('GET /plans?tarih=${Tarih.apiBicimi(bugun)}'));
    }, () => sunucu.istemci);
  });

  testWidgets('açılış: kayıtlı oturum varken sunucuya ulaşılamazsa bağlantı ekranı açılır', (tester) async {
    ekranBoyutu(tester);
    SharedPreferences.setMockInitialValues({'token': 't'});
    final sunucu = SahteSunucu()..kapali = true;
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.baslat();
      await tester.pumpWidget(ChangeNotifierProvider.value(value: oturum, child: const QuickTickUygulamasi()));
      await tester.pumpAndSettle();
      expect(find.text('Sunucuya bağlanılamadı'), findsOneWidget);
      // Token silinmez
      expect((await SharedPreferences.getInstance()).getString('token'), 't');

      sunucu.kapali = false;
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.byType(AnaIskelet), findsOneWidget);
    }, () => sunucu.istemci);
  });

  testWidgets('açılış: bağlantı ekranından giriş ekranına dönülür', (tester) async {
    ekranBoyutu(tester);
    SharedPreferences.setMockInitialValues({'token': 't'});
    final sunucu = SahteSunucu()..kapali = true;
    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.baslat();
      await tester.pumpWidget(ChangeNotifierProvider.value(value: oturum, child: const QuickTickUygulamasi()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Giriş ekranına dön'));
      await tester.pumpAndSettle();
      expect(find.byType(GirisEkrani), findsOneWidget);
    }, () => sunucu.istemci);
  });

  // ---------- Farklı ekran boyutları ----------

  // Küçük telefon, orta telefon, tasarım boyutu, büyük telefon ve tablet; büyük yazı boyutuyla da.
  // Taşma (overflow) olursa Flutter hata fırlatır ve test başarısız olur.
  const boyutlar = [(320.0, 568.0), (360.0, 640.0), (390.0, 844.0), (412.0, 915.0), (800.0, 1280.0)];
  for (final (genislik, yukseklik) in boyutlar) {
    for (final olcek in [1.0, 1.3]) {
      testWidgets('ekran boyutu ${genislik.toInt()}×${yukseklik.toInt()}, yazı ölçeği $olcek: sekmelerde taşma yok', (
        tester,
      ) async {
        ekranBoyutu(tester, genislik: genislik, yukseklik: yukseklik);
        final sunucu = SahteSunucu();
        final su = sunucu.aliskanlikEkle('💧', 'Su içtim', 8, birim: 'bardak', eklenme: Tarih.apiBicimi(gecenAy));
        sunucu.aliskanlikEkle('🚶', 'Akşam yürüyüşü ve esneme', 30, birim: 'dakika', eklenme: '2026-12-01');
        sunucu.miktarlar['${su['id']}|${Tarih.apiBicimi(bugun)}'] = 12345;
        sunucu.istatistikler['${su['id']}|$buAy'] = {'sayilan_gun': 31, 'hedef_tuttu': 31, 'en_uzun_seri': 31};
        sunucu.planlar.add({
          'id': 1,
          'tarih': Tarih.apiBicimi(bugun),
          'baslangic_saati': '09:00:00',
          'bitis_saati': '10:30:00',
          'baslik': 'Mobil uygulama geliştirme dersi ve proje sunumu',
          'aciklama': 'Derslik B-204, 2. sınıf içi gösterim',
          'renk': '#B9CCF5',
          'tamamlandi': false,
        });

        await http.runWithClient(() async {
          final oturum = await girisYap();
          await tester.pumpWidget(uygulama(oturum, yaziOlcegi: olcek));
          await tester.pumpAndSettle();
          expect(find.text('Mobil uygulama geliştirme dersi ve proje sunumu'), findsOneWidget);

          await tester.tap(find.text('Ay'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Alışkanlıklar').last);
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel('Su içtim ayrıntısını aç/kapat'));
          await tester.pumpAndSettle();
          expect(find.text('31/31'), findsOneWidget);
          await tester.tap(find.byTooltip('Alışkanlıkları düzenle'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Profil'));
          await tester.pumpAndSettle();
          expect(find.text('Yönetim Paneli'), findsOneWidget);

          await tester.tap(find.byTooltip('Genel ekleme'));
          await tester.pumpAndSettle();
          // Küçük ekranda tür kartları kaydırılarak görünür
          await tester.scrollUntilVisible(
            find.text('Alışkanlık'),
            80,
            scrollable: find.descendant(of: find.byType(GenelEkleme), matching: find.byType(Scrollable)).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Alışkanlık'));
          await tester.pumpAndSettle();
        }, () => sunucu.istemci);
      });
    }
  }
}
