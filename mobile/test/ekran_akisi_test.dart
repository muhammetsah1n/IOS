import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quick_tick/bilesenler/genel_ekleme.dart';
import 'package:quick_tick/ekranlar/ana_iskelet.dart';
import 'package:quick_tick/ekranlar/ana_sayfa.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:quick_tick/servisler/plan_deposu.dart';
import 'package:quick_tick/yardimcilar/tarih.dart';
import 'package:shared_preferences/shared_preferences.dart';

// API yerine bellekte plan tutan sahte sunucu
class SahteSunucu {
  final List<Map<String, dynamic>> planlar = [];
  final List<String> istekler = [];
  Map<String, dynamic>? sonGovde;
  int _sonId = 0;

  Map<String, dynamic> ekle(String tarih, String bas, String bit, String baslik) {
    final plan = {
      'id': ++_sonId,
      'tarih': tarih,
      'baslangic_saati': '$bas:00',
      'bitis_saati': '$bit:00',
      'baslik': baslik,
      'aciklama': null,
      'renk': '#CFE3B4',
      'tamamlandi': false,
    };
    planlar.add(plan);
    return plan;
  }

  MockClient get istemci => MockClient((istek) async {
        istekler.add('${istek.method} ${istek.url.path}');
        final yol = istek.url.path;
        if (yol == '/auth/giris') {
          return _json({
            'access_token': 't',
            'token_type': 'bearer',
            'kullanici': {'id': 1, 'ad': 'Şahnur', 'kullanici_adi': null, 'e_posta': 's@ornek.com', 'rol': 'kullanici'},
          });
        }
        if (istek.method == 'GET' && yol == '/plans') {
          final tarih = istek.url.queryParameters['tarih'];
          return _json([for (final p in planlar) if (p['tarih'] == tarih) p]);
        }
        if (istek.method == 'POST' && yol == '/plans') {
          final g = jsonDecode(istek.body) as Map<String, dynamic>;
          sonGovde = g;
          return _json(ekle(g['tarih'], g['baslangic_saati'], g['bitis_saati'], g['baslik']), 201);
        }
        final id = int.parse(yol.split('/').last);
        final i = planlar.indexWhere((p) => p['id'] == id);
        if (istek.method == 'PUT') {
          final g = jsonDecode(istek.body) as Map<String, dynamic>;
          final aciklama = (g['aciklama'] as String?)?.trim();
          planlar[i] = {
            ...g,
            'id': id,
            'baslangic_saati': '${g['baslangic_saati']}:00',
            'bitis_saati': '${g['bitis_saati']}:00',
            'aciklama': (aciklama == null || aciklama.isEmpty) ? null : aciklama,
          };
          return _json(planlar[i]);
        }
        planlar.removeAt(i);
        return http.Response('', 204);
      });

  static http.Response _json(Object veri, [int kod = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(veri)),
        kod,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('ana sayfa: kaydırma, düzenleme, ekleme, silme', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final sunucu = SahteSunucu();
    final bugun = DateTime.now();
    final bugunMetin = Tarih.apiBicimi(bugun);
    final yarinMetin = Tarih.apiBicimi(Tarih.gunEkle(bugun, 1));
    sunucu.ekle(bugunMetin, '10:00', '11:00', 'Toplantı');
    sunucu.ekle(yarinMetin, '08:00', '09:00', 'Yarınki koşu');

    await http.runWithClient(() async {
      final depo = PlanDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => Oturum()),
            ChangeNotifierProvider.value(value: depo),
          ],
          child: MaterialApp(home: Scaffold(body: AnaSayfa(profilAc: () {}))),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('${bugun.day}'), findsOneWidget);
      expect(find.text(Tarih.gunAdi(bugun)), findsOneWidget);
      expect(find.text('Toplantı'), findsOneWidget);

      // Sonraki gün oku
      await tester.tap(find.byTooltip('Sonraki gün'));
      await tester.pumpAndSettle();
      expect(find.text('Yarınki koşu'), findsOneWidget);
      expect(Tarih.apiBicimi(depo.seciliGun), yarinMetin);

      // Sola kaydırma ile geri
      await tester.fling(find.text('Yarınki koşu'), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Toplantı'), findsOneWidget);
      expect(Tarih.apiBicimi(depo.seciliGun), bugunMetin);

      // Düzenleme modu
      await tester.tap(find.byTooltip('Gün planını düzenle'));
      await tester.pumpAndSettle();
      expect(find.text('Bitti'), findsOneWidget);
      expect(find.text('Plan ekle'), findsOneWidget);

      // Adı değiştir ve Bitti'ye bas (alan açıkken)
      await tester.enterText(find.widgetWithText(TextField, 'Toplantı'), 'Proje toplantısı');
      await tester.enterText(find.widgetWithText(TextField, 'Açıklama'), 'Oda 3');
      await tester.tap(find.text('Bitti'));
      await tester.pumpAndSettle();
      expect(find.text('Proje toplantısı'), findsOneWidget);
      expect(find.text('Oda 3'), findsOneWidget);
      expect(sunucu.planlar.firstWhere((p) => p['tarih'] == bugunMetin)['baslik'], 'Proje toplantısı');

      // Plan ekle: 11:00'de başlar (son planın bitişi)
      await tester.tap(find.byTooltip('Gün planını düzenle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan ekle'));
      await tester.pumpAndSettle();
      expect(find.text('11:00'), findsNWidgets(2));
      expect(find.text('12:00'), findsOneWidget);

      // Boş ad kabul edilmez
      await tester.enterText(find.widgetWithText(TextField, 'Yeni plan'), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Plan adı boş olamaz.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Yeni plan'), findsOneWidget);

      // Sil
      final oncekiSayi = sunucu.planlar.length;
      await tester.tap(find.byTooltip('Planı sil').last);
      await tester.pumpAndSettle();
      expect(sunucu.planlar.length, oncekiSayi - 1);
      expect(find.widgetWithText(TextField, 'Yeni plan'), findsNothing);

      // Bitti işareti (düzenleme kapalıyken)
      await tester.tap(find.text('Bitti'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Proje toplantısı tamamlandı'));
      await tester.pumpAndSettle();
      expect(sunucu.planlar.firstWhere((p) => p['tarih'] == bugunMetin)['tamamlandi'], isTrue);

      // Gereksiz PUT gitmemeli: başlık(1) + tamamlandı(1)
      expect(sunucu.istekler.where((i) => i.startsWith('PUT')).length, 2);

      // Günlük sayfa: tam ekran açılır, orada yarına geçilir, dönünce ana sayfa da yarında olur
      await tester.tap(find.byTooltip('Günü tam ekran aç'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ana sayfaya dön'), findsOneWidget);
      expect(find.byTooltip('Sonraki gün'), findsNothing);
      await tester.fling(find.text('Proje toplantısı'), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Yarınki koşu'), findsOneWidget);
      await tester.tap(find.byTooltip('Ana sayfaya dön'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Sonraki gün'), findsOneWidget);
      expect(find.text('Yarınki koşu'), findsOneWidget);
      expect(Tarih.apiBicimi(depo.seciliGun), yarinMetin);
    }, () => sunucu.istemci);
  });

  testWidgets('genel ekleme: tür seçimi ve plan formu', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final sunucu = SahteSunucu();
    // 11 Kasım 2026 Çarşamba; haftası 9–15 Kasım
    final gun = DateTime(2026, 11, 11);
    DateTime? eklenenGun;

    await http.runWithClient(() async {
      final depo = PlanDeposu(token: 't', oturumDustu: () {});
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: depo,
          child: MaterialApp(
            home: Scaffold(body: GenelEkleme(baslangicGunu: gun, eklendi: (g) => eklenenGun = g)),
          ),
        ),
      );

      expect(find.text('Ne eklemek istersin?'), findsOneWidget);
      // Henüz hazır olmayan tür: hangi hafta geleceği söylenir
      await tester.tap(find.text('Yapılacak'));
      await tester.pump();
      expect(find.text('Bu özellik 5. haftada eklenecek.'), findsOneWidget);

      await tester.tap(find.text('Gün planı'));
      await tester.pumpAndSettle();
      expect(find.text('9 – 15 Kasım'), findsOneWidget);
      expect(find.text('Plan başlığı'), findsOneWidget);

      // Başlık yokken Ekle çalışmaz (buton dokunmaları almaz)
      await tester.tap(find.text('Ekle'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, isNull);

      // Sonraki haftaya geçip cuma gününü seç (20 Kasım)
      await tester.tap(find.byTooltip('Sonraki hafta'));
      await tester.pump();
      expect(find.text('16 – 22 Kasım'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('20 Kasım, Cuma'));
      await tester.enterText(find.widgetWithText(TextField, 'Örn. Proje toplantısı'), '  Diş randevusu ');
      await tester.enterText(find.widgetWithText(TextField, 'İsteğe bağlı'), 'Klinik');
      await tester.tap(find.bySemanticsLabel('Turuncu'));
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      // Ekleme sonrası pencereyi üst ekran kapatır; burada yükleniyor simgesi döndüğü için yalnızca bekliyoruz
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(sunucu.sonGovde, {
        'tarih': '2026-11-20',
        'baslangic_saati': '09:00',
        'bitis_saati': '10:00',
        'baslik': 'Diş randevusu',
        'aciklama': 'Klinik',
        'renk': '#F6B79A',
        'tamamlandi': false,
      });
      expect(eklenenGun, DateTime(2026, 11, 20));
    }, () => sunucu.istemci);
  });

  test('hafta yardımcıları', () {
    expect(Tarih.haftaBasi(DateTime(2026, 11, 11)), DateTime(2026, 11, 9));
    expect(Tarih.haftaBasi(DateTime(2026, 11, 9)), DateTime(2026, 11, 9));
    expect(Tarih.haftaBasi(DateTime(2026, 11, 15)), DateTime(2026, 11, 9));
    expect(Tarih.haftaAraligi(DateTime(2026, 10, 26)), '26 Ekim – 1 Kasım');
    expect(Tarih.kisaGunAdi(DateTime(2026, 11, 15)), 'Paz');
  });

  testWidgets('+ butonu: pencere açılır, × ile kapanır, plan eklenince o güne gidilir', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    final sunucu = SahteSunucu();
    final bugun = DateTime.now();
    final yarin = Tarih.gunEkle(bugun, 1);

    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 's@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: oturum, child: const MaterialApp(home: AnaIskelet())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gün'), findsOneWidget);
      expect(find.text('Ay'), findsOneWidget);
      expect(find.text('Bugün için plan yok.'), findsOneWidget);

      // Aç ve × ile kapat
      await tester.tap(find.byTooltip('Genel ekleme'));
      await tester.pumpAndSettle();
      expect(find.text('Ne eklemek istersin?'), findsOneWidget);
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Ne eklemek istersin?'), findsNothing);

      // Yarına plan ekle
      await tester.tap(find.byTooltip('Genel ekleme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gün planı'));
      await tester.pumpAndSettle();
      // Yarın bu haftada değilse (bugün pazar) önce sonraki haftaya geçilir
      if (yarin.weekday == 1) {
        await tester.tap(find.byTooltip('Sonraki hafta'));
        await tester.pump();
      }
      await tester.tap(find.bySemanticsLabel('${yarin.day} ${Tarih.ayAdi(yarin)}, ${Tarih.gunAdi(yarin)}'));
      await tester.enterText(find.widgetWithText(TextField, 'Örn. Proje toplantısı'), 'Kütüphane');
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();

      // Pencere kapandı, Gün sekmesi yarından açıldı ve plan görünüyor
      expect(find.text('Ne eklemek istersin?'), findsNothing);
      expect(find.text(Tarih.gunAdi(yarin)), findsOneWidget);
      expect(find.text('Kütüphane'), findsOneWidget);
      expect(sunucu.planlar.single['tarih'], Tarih.apiBicimi(yarin));
    }, () => sunucu.istemci);
  });
}
