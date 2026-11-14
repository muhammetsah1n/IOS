import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quick_tick/bilesenler/alt_menu.dart';
import 'package:quick_tick/bilesenler/butonlar.dart';
import 'package:quick_tick/bilesenler/gun_karti.dart';
import 'package:quick_tick/bilesenler/plan_karti.dart';
import 'package:quick_tick/modeller/plan.dart';
import 'package:quick_tick/yardimcilar/tarih.dart';
import 'package:quick_tick/ekranlar/giris_ekrani.dart';
import 'package:quick_tick/ekranlar/kayit_ekrani.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:quick_tick/yardimcilar/dogrulayicilar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Testlerde yazı tipleri internetten indirilmesin
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Dogrulayicilar', () {
    test('e-posta', () {
      expect(Dogrulayicilar.ePosta('ali@ornek.com'), isNull);
      expect(Dogrulayicilar.ePosta('ali@ornek'), isNotNull);
      expect(Dogrulayicilar.ePosta(''), isNotNull);
    });

    test('şifre en az 8 karakter', () {
      expect(Dogrulayicilar.yeniSifre('1234567'), isNotNull);
      expect(Dogrulayicilar.yeniSifre('12345678'), isNull);
    });

    test('şifre tekrar eşleşmeli', () {
      expect(Dogrulayicilar.sifreTekrar('abcdefgh', 'abcdefgh'), isNull);
      expect(Dogrulayicilar.sifreTekrar('abcdefgi', 'abcdefgh'), isNotNull);
    });
  });

  testWidgets('Giriş ekranı boş gönderilince hata gösterir', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GirisEkrani()));
    await tester.tap(find.text('Giriş yap'));
    await tester.pump();

    expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
    expect(find.text('Şifreni gir.'), findsOneWidget);
  });

  testWidgets('Kayıt ekranı şifre eşleşmeyince hata gösterir', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: KayitEkrani()));
    final alanlar = find.byType(TextFormField);
    await tester.enterText(alanlar.at(0), 'Ali');
    await tester.enterText(alanlar.at(1), 'ali@ornek.com');
    await tester.enterText(alanlar.at(2), '12345678');
    await tester.enterText(alanlar.at(3), '12345679');
    await tester.ensureVisible(find.text('Kayıt ol'));
    await tester.tap(find.text('Kayıt ol'));
    await tester.pump();

    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
    expect(find.text('Adını yaz.'), findsNothing);
  });

  test('Kayıtlı token yoksa oturum kapalı başlar', () async {
    SharedPreferences.setMockInitialValues({});
    final oturum = Oturum();
    await oturum.baslat();

    expect(oturum.hazir, isTrue);
    expect(oturum.girisYapildi, isFalse);
  });

  testWidgets('Alt menüde sekmeye dokununca sırası bildirilir', (tester) async {
    int? secilen;
    var artiSayisi = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AltMenu(
            seciliSekme: 0,
            sekmeSecildi: (sira) => secilen = sira,
            artiBasildi: () => artiSayisi++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Alışkanlıklar'));
    expect(secilen, 2);
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(artiSayisi, 1);
  });

  group('Plan', () {
    final json = {
      'id': 7,
      'tarih': '2026-11-03',
      'baslangic_saati': '09:00:00',
      'bitis_saati': '10:30:00',
      'baslik': 'Matematik çalış',
      'aciklama': null,
      'renk': '#B9CCF5',
      'tamamlandi': false,
    };

    test('API yanıtından okunur ve PUT için geri yazılır', () {
      final plan = Plan.fromJson(json);
      expect(plan.baslangic, '09:00');
      expect(plan.bitis, '10:30');

      final geri = plan.copyWith(tamamlandi: true).toJson();
      expect(geri['tarih'], '2026-11-03');
      expect(geri['baslangic_saati'], '09:00');
      expect(geri['tamamlandi'], isTrue);
      expect(geri['baslik'], 'Matematik çalış');
    });

    testWidgets('kutuya dokununca tamamlandı bildirilir', (tester) async {
      bool? yeniDeger;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlanKarti(plan: Plan.fromJson(json), tamamlandiDegisti: (d) => yeniDeger = d),
          ),
        ),
      );

      expect(find.text('Matematik çalış'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Matematik çalış tamamlandı'));
      expect(yeniDeger, isTrue);
    });
  });

  test('Plan copyWith: verilmeyen alan aynı kalır, boş açıklama silinir', () {
    final plan = Plan(
      id: 1,
      tarih: DateTime(2026, 11, 11),
      baslangic: '09:00',
      bitis: '10:00',
      baslik: 'Koşu',
      aciklama: 'Park',
      renk: '#B9CCF5',
      tamamlandi: false,
    );
    final yeni = plan.copyWith(bitis: '10:30', aciklama: '');
    expect(yeni.baslangic, '09:00');
    expect(yeni.bitis, '10:30');
    expect(yeni.baslik, 'Koşu');
    expect(yeni.aciklama, isNull);
  });

  test('Günler arası geçiş: sayfa numarası ve gün birbirine çevrilir', () {
    final bugun = DateTime(2026, 11, 11);
    expect(GunKarti.sayfaNo(bugun, bugun), GunKarti.ortaSayfa);
    expect(GunKarti.sayfaninGunu(bugun, GunKarti.ortaSayfa + 1), DateTime(2026, 11, 12));
    expect(GunKarti.sayfaninGunu(bugun, GunKarti.ortaSayfa - 11), DateTime(2026, 10, 31));
    // Yıl geçişi ve yaz saati değişimi (29 Mart 2026) gün sayısını bozmamalı
    expect(Tarih.gunEkle(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
    expect(Tarih.gunFarki(DateTime(2026, 3, 30), DateTime(2026, 3, 28)), 2);
    final ileri = GunKarti.sayfaninGunu(bugun, GunKarti.ortaSayfa + 200);
    expect(GunKarti.sayfaNo(bugun, ileri), GunKarti.ortaSayfa + 200);
  });

  testWidgets('Yuvarlak butona dokununca çalışır', (tester) async {
    var basildi = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: YuvarlakButon(ikon: Icons.chevron_right_rounded, aciklama: 'Sonraki gün', onTap: () => basildi++),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Sonraki gün'));
    expect(basildi, 1);
  });

  test('Türkçe tarih yardımcıları', () {
    final gun = DateTime(2026, 11, 3, 9);
    expect(Tarih.gunAdi(gun), 'Salı');
    expect(Tarih.ayYil(gun), 'Kasım 2026');
    expect(Tarih.apiBicimi(gun), '2026-11-03');
    expect(Tarih.selamlama(gun), 'Günaydın');
  });
}
