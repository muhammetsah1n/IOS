import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quick_tick/bilesenler/genel_ekleme.dart';
import 'package:quick_tick/bilesenler/gun_karti.dart';
import 'package:quick_tick/ekranlar/ana_iskelet.dart';
import 'package:quick_tick/ekranlar/ana_sayfa.dart';
import 'package:quick_tick/servisler/gorev_deposu.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:quick_tick/servisler/plan_deposu.dart';
import 'package:quick_tick/yardimcilar/tarih.dart';
import 'package:shared_preferences/shared_preferences.dart';

// API yerine bellekte plan, görev grubu ve görev tutan sahte sunucu
class SahteSunucu {
  final List<Map<String, dynamic>> planlar = [];
  // Her grup: id, tarih, ad, tur, gorevler (liste)
  final List<Map<String, dynamic>> gruplar = [];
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

  Map<String, dynamic> grupEkle(String tarih, String? ad, {String tur = 'gunluk'}) {
    final grup = {'id': ++_sonId, 'tarih': tarih, 'ad': ad, 'tur': tur, 'gorevler': <Map<String, dynamic>>[]};
    gruplar.add(grup);
    return grup;
  }

  Map<String, dynamic> gorevEkle(Map<String, dynamic> grup, String metin, {bool tamamlandi = false}) {
    final gorev = {'id': ++_sonId, 'grup_id': grup['id'], 'metin': metin, 'tamamlandi': tamamlandi};
    (grup['gorevler'] as List).add(gorev);
    return gorev;
  }

  List<Map<String, dynamic>> get tumGorevler => [for (final g in gruplar) ...(g['gorevler'] as List).cast()];

  http.Response? _gorevIstegi(http.Request istek) {
    final yol = istek.url.path;
    final govde = istek.body.isEmpty ? <String, dynamic>{} : jsonDecode(istek.body) as Map<String, dynamic>;
    if (yol == '/gorev-gruplari' && istek.method == 'GET') {
      final tarih = DateTime.parse(istek.url.queryParameters['tarih']!);
      final pazartesi = Tarih.apiBicimi(Tarih.haftaBasi(tarih));
      return _json([
        for (final g in gruplar)
          if ((g['tur'] == 'gunluk' && g['tarih'] == Tarih.apiBicimi(tarih)) ||
              (g['tur'] == 'haftalik' && g['tarih'] == pazartesi))
            g,
      ]);
    }
    if (yol == '/gorev-gruplari' && istek.method == 'POST') {
      return _json(grupEkle(govde['tarih'], govde['ad']), 201);
    }
    if (yol.startsWith('/gorev-gruplari/')) {
      final id = int.parse(yol.split('/').last);
      final grup = gruplar.firstWhere((g) => g['id'] == id);
      if (istek.method == 'PUT') {
        grup['ad'] = govde['ad'];
        return _json(grup);
      }
      gruplar.remove(grup);
      return http.Response('', 204);
    }
    if (yol == '/gorevler' && istek.method == 'POST') {
      sonGovde = govde;
      var grup = govde['grup_id'] == null ? null : gruplar.firstWhere((g) => g['id'] == govde['grup_id']);
      if (grup == null) {
        final tur = govde['tur'] as String;
        var tarih = govde['tarih'] as String;
        if (tur == 'haftalik') tarih = Tarih.apiBicimi(Tarih.haftaBasi(DateTime.parse(tarih)));
        final eslesen = gruplar.where((g) => g['ad'] == null && g['tur'] == tur && g['tarih'] == tarih);
        grup = eslesen.isEmpty ? grupEkle(tarih, null, tur: tur) : eslesen.first;
      }
      return _json(gorevEkle(grup, govde['metin']), 201);
    }
    if (yol.startsWith('/gorevler/')) {
      final id = int.parse(yol.split('/').last);
      final grup = gruplar.firstWhere((g) => (g['gorevler'] as List).any((x) => x['id'] == id));
      final liste = grup['gorevler'] as List;
      final i = liste.indexWhere((x) => x['id'] == id);
      if (istek.method == 'PUT') {
        liste[i] = {...liste[i] as Map<String, dynamic>, 'metin': govde['metin'], 'tamamlandi': govde['tamamlandi']};
        return _json(liste[i]);
      }
      liste.removeAt(i);
      if (grup['ad'] == null && liste.isEmpty) gruplar.remove(grup);
      return http.Response('', 204);
    }
    return null;
  }

  MockClient get istemci => MockClient((istek) async {
        istekler.add('${istek.method} ${istek.url.path}');
        final yol = istek.url.path;
        final gorevYaniti = _gorevIstegi(istek);
        if (gorevYaniti != null) return gorevYaniti;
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
            ChangeNotifierProvider(create: (_) => GorevDeposu(token: 't', oturumDustu: () {})),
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
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: depo),
            ChangeNotifierProvider(create: (_) => GorevDeposu(token: 't', oturumDustu: () {})),
          ],
          child: MaterialApp(
            home: Scaffold(body: GenelEkleme(baslangicGunu: gun, eklendi: (g) => eklenenGun = g)),
          ),
        ),
      );

      expect(find.text('Ne eklemek istersin?'), findsOneWidget);
      // Henüz hazır olmayan tür: hangi hafta geleceği söylenir
      await tester.tap(find.text('Alışkanlık'));
      await tester.pump();
      expect(find.text('Bu özellik 8. haftada eklenecek.'), findsOneWidget);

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

  // ---------- 5. hafta: Yapılacaklar ----------

  // 11 Kasım 2026 Çarşamba (haftası 9–15 Kasım) için gruplar, grupsuz görev ve haftalık yapılacak
  SahteSunucu yapilacakSunucusu() {
    final sunucu = SahteSunucu();
    final mat = sunucu.grupEkle('2026-11-11', 'Matematik');
    sunucu.gorevEkle(mat, 'Türev çalış', tamamlandi: true);
    sunucu.gorevEkle(mat, 'Test çöz');
    final grupsuz = sunucu.grupEkle('2026-11-11', null);
    sunucu.gorevEkle(grupsuz, 'Faturayı öde');
    final haftalik = sunucu.grupEkle('2026-11-09', null, tur: 'haftalik');
    sunucu.gorevEkle(haftalik, 'Camları sil');
    return sunucu;
  }

  Future<GorevDeposu> gunKartiniAc(WidgetTester tester, DateTime gun) async {
    // Kartın tamamı ekrana sığsın diye uzun bir ekran
    tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final gorevler = GorevDeposu(token: 't', oturumDustu: () {});
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlanDeposu(token: 't', oturumDustu: () {})),
          ChangeNotifierProvider.value(value: gorevler),
        ],
        child: MaterialApp(home: Scaffold(body: GunKarti(gun: gun))),
      ),
    );
    await tester.pumpAndSettle();
    return gorevler;
  }

  testWidgets('yapılacaklar: gruplar, ilerleme, işaretleme, haftalık', (tester) async {
    final sunucu = yapilacakSunucusu();

    await http.runWithClient(() async {
      await gunKartiniAc(tester, DateTime(2026, 11, 11));

      expect(find.text('Yapılacaklar'), findsOneWidget);
      expect(find.text('Matematik'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('Faturayı öde'), findsOneWidget);
      expect(find.text('Haftalık yapılacaklar'), findsOneWidget);
      expect(find.text('0 / 1'), findsOneWidget);
      expect(find.bySemanticsLabel('İlerleme yüzde 50'), findsOneWidget);

      // Grup sırası: adlı gruplar, grupsuz görevler, haftalık
      double y(String metin) => tester.getTopLeft(find.text(metin)).dy;
      expect(y('Test çöz') < y('Faturayı öde'), isTrue);
      expect(y('Faturayı öde') < y('Camları sil'), isTrue);

      // Görevi işaretle: sayaç ve sunucu güncellenir
      await tester.tap(find.bySemanticsLabel('Test çöz tamamlandı'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.bySemanticsLabel('İlerleme yüzde 100'), findsOneWidget);
      expect(sunucu.tumGorevler.firstWhere((g) => g['metin'] == 'Test çöz')['tamamlandi'], isTrue);

      // Haftalık görevi işaretle
      await tester.tap(find.bySemanticsLabel('Camları sil tamamlandı'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  testWidgets('yapılacaklar: haftalık görev haftanın başka gününde de görünür; boş gün mesajı', (tester) async {
    final sunucu = yapilacakSunucusu();

    await http.runWithClient(() async {
      // Aynı haftanın pazarı: günlük gruplar yok, haftalık var
      await gunKartiniAc(tester, DateTime(2026, 11, 15));
      expect(find.text('Matematik'), findsNothing);
      expect(find.text('Camları sil'), findsOneWidget);
    }, () => sunucu.istemci);

    await http.runWithClient(() async {
      // Sonraki hafta: hiç yapılacak yok
      await gunKartiniAc(tester, DateTime(2026, 11, 16));
      expect(find.text('Camları sil'), findsNothing);
      expect(find.text('Bu gün için yapılacak yok.'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  testWidgets('yapılacaklar düzenleme modu: ekle, yeniden adlandır, sil', (tester) async {
    final sunucu = yapilacakSunucusu();

    await http.runWithClient(() async {
      final depo = await gunKartiniAc(tester, DateTime(2026, 11, 11));
      final turevKonumu = tester.getTopLeft(find.text('Türev çalış'));

      await tester.tap(find.byTooltip('Yapılacakları düzenle'));
      await tester.pumpAndSettle();
      expect(depo.duzenlemeModu, isTrue);
      expect(find.text('Grup ekle'), findsOneWidget);
      // Grubun içindeki iki "Görev ekle" (Matematik, Haftalık) ve alttaki bir tane
      expect(find.text('Görev ekle'), findsNWidgets(3));
      expect(find.byTooltip('Görevi sil'), findsNWidgets(4));
      expect(find.byTooltip('Grubu sil'), findsOneWidget);
      expect(find.byTooltip('Haftalık yapılacakları sil'), findsOneWidget);

      // Düzenlemeye girince yazı yerinden oynamaz (onay kutusunun yerine çöp kutusu gelir)
      expect(tester.getTopLeft(find.text('Türev çalış')), turevKonumu);

      // Grubu yeniden adlandır
      await tester.enterText(find.widgetWithText(TextField, 'Matematik'), 'Fizik');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sunucu.gruplar.first['ad'], 'Fizik');

      // Görev metnini değiştir; boş bırakılırsa eski metin geri gelir
      await tester.enterText(find.widgetWithText(TextField, 'Faturayı öde'), '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Görev boş olamaz.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Faturayı öde'), findsOneWidget);

      // Alttaki "Görev ekle": grupsuz görevlere "Yeni görev" eklenir
      await tester.tap(find.text('Görev ekle').last);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, {'metin': 'Yeni görev', 'tarih': '2026-11-11', 'tur': 'gunluk'});
      expect(find.widgetWithText(TextField, 'Yeni görev'), findsOneWidget);

      // Haftalık kutudaki "Görev ekle"
      await tester.tap(find.text('Görev ekle').at(1));
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, {'metin': 'Yeni görev', 'tarih': '2026-11-11', 'tur': 'haftalik'});
      expect(sunucu.gruplar.where((g) => g['tur'] == 'haftalik').single['gorevler'], hasLength(2));

      // Grup ekle: "Yeni grup" adıyla açılır
      await tester.tap(find.text('Grup ekle'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Yeni grup'), findsOneWidget);
      expect(find.byTooltip('Grubu sil'), findsNWidgets(2));

      // Görev sil
      final oncekiSayi = sunucu.tumGorevler.length;
      await tester.tap(find.byTooltip('Görevi sil').first);
      await tester.pumpAndSettle();
      expect(sunucu.tumGorevler.length, oncekiSayi - 1);

      // Grubu sil: görevleriyle birlikte gider
      await tester.tap(find.byTooltip('Grubu sil').first);
      await tester.pumpAndSettle();
      expect(sunucu.gruplar.any((g) => g['ad'] == 'Fizik'), isFalse);
      expect(find.widgetWithText(TextField, 'Fizik'), findsNothing);

      // Bitti: düzenleme kapanır, yazılar normal görünür
      await tester.tap(find.text('Bitti'));
      await tester.pumpAndSettle();
      expect(depo.duzenlemeModu, isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Faturayı öde'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  Future<void> genelEklemeyiAc(WidgetTester tester, DateTime gun, ValueChanged<DateTime> eklendi) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlanDeposu(token: 't', oturumDustu: () {})),
          ChangeNotifierProvider(create: (_) => GorevDeposu(token: 't', oturumDustu: () {})),
        ],
        child: MaterialApp(home: Scaffold(body: GenelEkleme(baslangicGunu: gun, eklendi: eklendi))),
      ),
    );
  }

  testWidgets('genel ekleme: yapılacak formu (grupsuz, mevcut grup, yeni grup)', (tester) async {
    final sunucu = yapilacakSunucusu();
    DateTime? eklenenGun;

    await http.runWithClient(() async {
      await genelEklemeyiAc(tester, DateTime(2026, 11, 11), (g) => eklenenGun = g);
      await tester.tap(find.text('Yapılacak'));
      await tester.pumpAndSettle();

      expect(find.text('9 – 15 Kasım'), findsOneWidget);
      // Günün grupları seçenek olarak gelir
      expect(find.text('Grupsuz'), findsOneWidget);
      expect(find.text('Matematik'), findsOneWidget);
      expect(find.text('+ Yeni grup'), findsOneWidget);

      // Metin yokken Ekle çalışmaz
      await tester.tap(find.text('Ekle'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, isNull);

      // Mevcut gruba ekle
      await tester.enterText(find.widgetWithText(TextField, 'Örn. Faturayı öde'), ' Limit çalış ');
      await tester.tap(find.text('Matematik'));
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      // Pencereyi üst ekran kapatır; burada yükleniyor simgesi döndüğü için yalnızca bekliyoruz
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(sunucu.sonGovde, {'metin': 'Limit çalış', 'grup_id': sunucu.gruplar.first['id'], 'tarih': '2026-11-11', 'tur': 'gunluk'});
      expect(eklenenGun, DateTime(2026, 11, 11));
    }, () => sunucu.istemci);
  });

  testWidgets('genel ekleme: yeni grupla yapılacak ve gün değişince grup seçimi', (tester) async {
    final sunucu = yapilacakSunucusu();
    DateTime? eklenenGun;

    await http.runWithClient(() async {
      await genelEklemeyiAc(tester, DateTime(2026, 11, 11), (g) => eklenenGun = g);
      await tester.tap(find.text('Yapılacak'));
      await tester.pumpAndSettle();

      // Başka güne geçince o günün grupları gelir (12 Kasım'da grup yok)
      await tester.tap(find.bySemanticsLabel('12 Kasım, Perşembe'));
      await tester.pumpAndSettle();
      expect(find.text('Matematik'), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'Örn. Faturayı öde'), 'Sunum hazırla');
      await tester.tap(find.text('+ Yeni grup'));
      await tester.pump();
      // Yeni grubun adı yazılmadan Ekle çalışmaz
      await tester.tap(find.text('Ekle'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(sunucu.sonGovde, isNull);

      await tester.enterText(find.widgetWithText(TextField, 'Yeni grubun adı'), 'İş');
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      // Pencereyi üst ekran kapatır; burada yükleniyor simgesi döndüğü için yalnızca bekliyoruz
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final grup = sunucu.gruplar.firstWhere((g) => g['ad'] == 'İş');
      expect(grup['tarih'], '2026-11-12');
      expect((grup['gorevler'] as List).single['metin'], 'Sunum hazırla');
      expect(eklenenGun, DateTime(2026, 11, 12));
    }, () => sunucu.istemci);
  });

  testWidgets('genel ekleme: haftalık yapılacak formu', (tester) async {
    final sunucu = SahteSunucu();
    DateTime? eklenenGun;

    await http.runWithClient(() async {
      await genelEklemeyiAc(tester, DateTime(2026, 11, 11), (g) => eklenenGun = g);
      await tester.tap(find.text('Haftalık yapılacak'));
      await tester.pumpAndSettle();

      // Yalnızca hafta seçilir, gün çipleri yok
      expect(find.text('Hafta'), findsOneWidget);
      expect(find.bySemanticsLabel('11 Kasım, Çarşamba'), findsNothing);
      expect(find.text('Grup'), findsNothing);

      await tester.tap(find.byTooltip('Sonraki hafta'));
      await tester.pump();
      expect(find.text('16 – 22 Kasım'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Örn. Camları sil'), 'Çamaşır');
      await tester.pump();
      await tester.tap(find.text('Ekle'));
      // Pencereyi üst ekran kapatır; burada yükleniyor simgesi döndüğü için yalnızca bekliyoruz
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(sunucu.sonGovde, {'metin': 'Çamaşır', 'tarih': '2026-11-18', 'tur': 'haftalik'});
      // Haftalık grup haftanın pazartesisine kaydedilir
      expect(sunucu.gruplar.single['tarih'], '2026-11-16');
      expect(eklenenGun, DateTime(2026, 11, 18));
    }, () => sunucu.istemci);
  });
}
