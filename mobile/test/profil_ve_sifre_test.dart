import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:quick_tick/ekranlar/ana_iskelet.dart';
import 'package:quick_tick/ekranlar/giris_ekrani.dart';
import 'package:quick_tick/servisler/oturum.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 7. hafta: profil ve şifre sıfırlama uç noktalarını taklit eden sahte sunucu
class SahteSunucu {
  Map<String, dynamic> kullanici = {
    'id': 1,
    'ad': 'Şahnur',
    'kullanici_adi': null,
    'e_posta': 's@ornek.com',
    'rol': 'kullanici',
    'profil_foto': null,
    'kapak_foto': null,
  };
  String sifre = 'eskisifre1';
  final String dogruKod = '123456';
  int kodIstegi = 0;
  final List<String> istekler = [];

  MockClient get istemci => MockClient((istek) async {
        final yol = istek.url.path;
        istekler.add('${istek.method} $yol');
        final govde = istek.body.isEmpty ? <String, dynamic>{} : jsonDecode(istek.body) as Map<String, dynamic>;

        switch ((istek.method, yol)) {
          case ('POST', '/auth/giris'):
            return _json({'access_token': 't', 'token_type': 'bearer', 'kullanici': kullanici});
          case ('PATCH', '/profil'):
            if (govde['kullanici_adi'] == 'alinmis') {
              return _json({'detail': 'Bu kullanıcı adı başka biri tarafından alınmış.'}, 409);
            }
            kullanici = {...kullanici, ...govde};
            return _json(kullanici);
          case ('PUT', '/profil/sifre'):
            if (govde['eski_sifre'] != sifre) return _json({'detail': 'Eski şifren hatalı.'}, 400);
            sifre = govde['yeni_sifre'] as String;
            return _json({'mesaj': 'Şifren değiştirildi.'});
          case ('POST', '/auth/sifre-sifirlama/kod'):
            kodIstegi++;
            return _json({'mesaj': 'Bu e-posta adresiyle bir hesap varsa 6 haneli kod gönderildi.'});
          case ('POST', '/auth/sifre-sifirlama/dogrula'):
            if (govde['kod'] != dogruKod) return _json({'detail': 'Kod hatalı. Lütfen tekrar dene.'}, 400);
            return _json({'mesaj': 'Kod doğru.'});
          case ('POST', '/auth/sifre-sifirlama/yeni-sifre'):
            if (govde['kod'] != dogruKod) return _json({'detail': 'Kod hatalı. Lütfen tekrar dene.'}, 400);
            sifre = govde['yeni_sifre'] as String;
            return _json({'mesaj': 'Şifren güncellendi.'});
        }
        // Gün sayfasının istekleri (planlar, görevler, not): boş
        if (yol == '/gunluk-notlar') return _json(null);
        return _json([]);
      });

  static http.Response _json(Object? veri, [int kod = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(veri)),
        kod,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  void ekranBoyutu(WidgetTester tester) {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('şifremi unuttum: e-posta → kod → yeni şifre → giriş ekranı', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();

    await http.runWithClient(() async {
      await tester.pumpWidget(
        ChangeNotifierProvider(create: (_) => Oturum(), child: const MaterialApp(home: GirisEkrani())),
      );
      await tester.tap(find.text('Şifremi unuttum'));
      await tester.pumpAndSettle();
      expect(find.text('Şifreni mi unuttun?'), findsOneWidget);

      // Geçersiz e-posta: istek gitmez
      await tester.enterText(find.byType(TextFormField), 'abc');
      await tester.tap(find.text('Kod gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
      expect(sunucu.kodIstegi, 0);

      await tester.enterText(find.byType(TextFormField), 'S@Ornek.com ');
      await tester.tap(find.text('Kod gönder'));
      await tester.pumpAndSettle();
      expect(sunucu.kodIstegi, 1);
      expect(find.text('Kodu gir'), findsOneWidget);
      // E-posta küçük harfe çevrilip kod ekranında gösterilir
      expect(find.textContaining('s@ornek.com', findRichText: true), findsOneWidget);

      // Eksik kod: yerel doğrulama
      await tester.enterText(find.byType(TextFormField), '123');
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();
      expect(find.text('6 haneli kodu gir.'), findsOneWidget);

      // Yanlış kod: API'nin mesajı alanın altında
      await tester.enterText(find.byType(TextFormField), '111111');
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Kod hatalı. Lütfen tekrar dene.'), findsOneWidget);

      // Rakam olmayan karakterler yazılamaz
      await tester.enterText(find.byType(TextFormField), '12a3456');
      expect(find.text('123456'), findsOneWidget);

      await tester.tap(find.text('Tekrar gönder'));
      await tester.pumpAndSettle();
      expect(sunucu.kodIstegi, 2);
      expect(find.text('Kod tekrar gönderildi.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '123456');
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni şifre belirle'), findsOneWidget);

      // Kısa ve eşleşmeyen şifre
      await tester.enterText(find.byType(TextFormField).at(0), 'kisa');
      await tester.enterText(find.byType(TextFormField).at(1), 'baska');
      await tester.tap(find.text('Şifreyi güncelle'));
      await tester.pumpAndSettle();
      expect(find.text('En az 8 karakter olmalı.'), findsOneWidget);
      expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'yenisifre1');
      await tester.enterText(find.byType(TextFormField).at(1), 'yenisifre1');
      await tester.tap(find.text('Şifreyi güncelle'));
      await tester.pumpAndSettle();

      expect(sunucu.sifre, 'yenisifre1');
      expect(find.text('Giriş yap'), findsOneWidget);
      expect(find.text('Şifren güncellendi. Yeni şifrenle giriş yap.'), findsOneWidget);
    }, () => sunucu.istemci);
  });

  testWidgets('profil: kullanıcı bilgileri, kullanıcı adı, e-posta, şifre değiştir, çıkış', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();

    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 's@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: oturum, child: const MaterialApp(home: AnaIskelet())),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(', Şahnur'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Kullanıcı Bilgileri'), findsOneWidget);
      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Çıkış yap'), findsOneWidget);

      await tester.tap(find.text('Kullanıcı Bilgileri'));
      await tester.pumpAndSettle();
      expect(find.text('s@ornek.com'), findsOneWidget);
      expect(find.text('Şifre değiştir'), findsOneWidget);

      // --- Kullanıcı adı ---
      await tester.tap(find.text('Kullanıcı adı'));
      await tester.pumpAndSettle();
      expect(find.text('Uygulamada görünen kullanıcı adını güncelle.'), findsOneWidget);
      // Alan şu anki adla dolu gelir
      expect(find.widgetWithText(TextField, 'Şahnur'), findsOneWidget);

      await tester.enterText(find.byType(TextField), ' a ');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Kullanıcı adı en az 2 karakter olmalı.'), findsOneWidget);
      expect(sunucu.istekler.where((i) => i == 'PATCH /profil'), isEmpty);

      await tester.enterText(find.byType(TextField), 'alinmis');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Bu kullanıcı adı başka biri tarafından alınmış.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Fleabag ');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(find.text('Kullanıcı adın güncellendi.'), findsOneWidget);
      expect(sunucu.kullanici['kullanici_adi'], 'Fleabag');
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Tamamlandı'), findsNothing);

      await tester.tap(find.byTooltip('Kullanıcı bilgilerine dön'));
      await tester.pumpAndSettle();
      // Başlıktaki ad ve satırdaki değer yeni kullanıcı adı
      expect(find.text('Fleabag'), findsNWidgets(2));

      // --- E-posta ---
      await tester.tap(find.text('E-posta'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'gecersiz@');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Geçerli bir e-posta adresi gir.'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'yeni@ornek.com');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('E-posta adresin güncellendi.'), findsOneWidget);
      // Pencerenin dışına dokununca da kapanır
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(find.text('yeni@ornek.com'), findsOneWidget);

      // --- Şifre değiştir ---
      await tester.tap(find.text('Şifre değiştir'));
      await tester.pumpAndSettle();
      final alanlar = find.byType(TextField);
      await tester.enterText(alanlar.at(0), 'eskisifre1');
      await tester.enterText(alanlar.at(1), 'yenisifre1');
      await tester.enterText(alanlar.at(2), 'yenisifre2');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni şifreler eşleşmiyor.'), findsOneWidget);

      await tester.enterText(alanlar.at(0), 'yanlis');
      await tester.enterText(alanlar.at(2), 'yenisifre1');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Eski şifren hatalı.'), findsOneWidget);

      await tester.enterText(alanlar.at(0), 'eskisifre1');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Şifren değiştirildi.'), findsOneWidget);
      expect(sunucu.sifre, 'yenisifre1');
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      // Alanlar temizlenir
      expect(find.widgetWithText(TextField, 'eskisifre1'), findsNothing);

      // Geri: Kullanıcı Bilgileri → (geri tuşu) Profil ayarları
      await tester.tap(find.byTooltip('Kullanıcı bilgilerine dön'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Profil ayarlarına dön'));
      await tester.pumpAndSettle();
      expect(find.text('Çıkış yap'), findsOneWidget);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      expect(oturum.girisYapildi, isFalse);
    }, () => sunucu.istemci);
  });

  testWidgets('profil: Android geri tuşu önce Kullanıcı Bilgileri\'ni kapatır', (tester) async {
    ekranBoyutu(tester);
    final sunucu = SahteSunucu();

    await http.runWithClient(() async {
      final oturum = Oturum();
      await oturum.girisYap(ePosta: 's@ornek.com', sifre: 'x', beniHatirla: false);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: oturum, child: const MaterialApp(home: AnaIskelet())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcı Bilgileri'));
      await tester.pumpAndSettle();
      expect(find.text('Şifre değiştir'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Şifre değiştir'), findsNothing);
      expect(find.text('Kullanıcı Bilgileri'), findsOneWidget);

      // Bir daha geri: Gün sekmesi
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Kullanıcı Bilgileri'), findsNothing);
      expect(find.textContaining(', Şahnur'), findsOneWidget);
    }, () => sunucu.istemci);
  });
}
