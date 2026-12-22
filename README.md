# Quick-TicK

Günlük planları, yapılacakları ve alışkanlıkları tek yerde toplayan dijital ajanda uygulaması.
BLM4587 IOS İle Mobil Uygulama Geliştirme I (Flutter) dönem projesi, 2026–2027 Güz.

## İçindekiler

1. [Depo yapısı](#depo-yapısı) ve [gereksinimler](#gereksinimler)
2. [Hızlı başlangıç](#hızlı-başlangıç)
3. [Web API](#web-api-api): veritabanı, `.env`, migration, çalıştırma, uç noktalar
4. [Mobil uygulama](#mobil-uygulama-mobile): `flutter pub get`, `flutter run`, API adresi, testler
5. [Sorun giderme](#sorun-giderme)
6. [Veritabanı tabloları](#veritabanı-tabloları) ve [haftalık ilerleme](#haftalık-ilerleme)

## Depo yapısı

| Klasör | İçerik |
|---|---|
| `api/` | Web API — Python, FastAPI, SQLAlchemy, Alembic, PostgreSQL |
| `mobile/` | Mobil uygulama — Flutter (Android) |

## Gereksinimler

- Python 3.12 veya üzeri
- PostgreSQL 16 veya üzeri
- Flutter 3.47 (Dart 3.13) — `flutter --version` ile kontrol edin, `flutter doctor` ile eksikleri görün
- Android emülatörü ya da gerçek Android cihaz (USB hata ayıklaması açık)

## Hızlı başlangıç

Her şey kuruluysa iki terminalde şu komutlar yeterlidir (ayrıntılar aşağıdaki bölümlerde):

```bash
# 1. terminal: API
psql -U postgres -c "CREATE DATABASE quicktick;"   # yalnızca ilk kurulumda
cd api
python -m venv .venv && .venv\Scripts\activate     # macOS / Linux: source .venv/bin/activate
pip install -r requirements.txt
copy .env.example .env                              # macOS / Linux: cp; sonra .env içini doldurun
alembic upgrade head
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# 2. terminal: mobil uygulama (emülatör açıkken)
cd mobile
flutter pub get
flutter run
```

## Web API (`api/`)

### 1. Veritabanını oluşturma

> **Türkçe Windows'ta kurulum:** PostgreSQL kurulumu `locale name "Turkish_Türkiye.1254" contains non-ASCII characters`
> hatasıyla yarıda kalırsa kurulumda bölge (locale) olarak `tr-TR` seçin. Komut satırından:
> `winget install --id PostgreSQL.PostgreSQL.18 --override "--mode unattended --superpassword SIFRE --locale tr-TR"`

PostgreSQL kurulduktan sonra boş bir veritabanı açın:

```bash
psql -U postgres -c "CREATE DATABASE quicktick;"
```

### 2. Sanal ortam ve paketler

```bash
cd api
python -m venv .venv
# Windows:
.venv\Scripts\activate
# macOS / Linux:
source .venv/bin/activate

pip install -r requirements.txt
```

### 3. `.env` dosyası

`api/.env.example` dosyasını `api/.env` adıyla kopyalayın ve kendi veritabanı bilgilerinizi yazın:

```
DATABASE_URL=postgresql+psycopg2://postgres:SIFRENIZ@localhost:5432/quicktick
JWT_GIZLI_ANAHTAR=uzun_rastgele_bir_anahtar
JWT_SURE_DAKIKA=10080
```

JWT anahtarı üretmek için: `python -c "import secrets; print(secrets.token_hex(32))"`

**Şifre sıfırlama e-postası (isteğe bağlı):** "Şifremi unuttum" akışındaki 6 haneli kod e-postayla
gönderilir. Bunun için `.env` dosyasına SMTP bilgilerini ekleyin (Gmail için hesabın
"Uygulama şifresi" kullanılır):

```
SMTP_SUNUCU=smtp.gmail.com
SMTP_PORT=587
SMTP_KULLANICI=ornek@gmail.com
SMTP_SIFRE=uygulama_sifresi
SMTP_GONDEREN=ornek@gmail.com
```

`SMTP_SUNUCU` boş bırakılırsa e-posta gönderilmez; kod, API'nin çalıştığı konsola yazılır
(`SMTP ayarlı değil. ... için şifre sıfırlama kodu: 123456`). Geliştirirken bu yeterlidir.

`.env` dosyası `.gitignore` içindedir; şifreler depoya gönderilmez.

### 4. Migration (tabloları oluşturma)

```bash
alembic upgrade head
```

Model değişikliğinden sonra yeni migration üretmek için:

```bash
alembic revision --autogenerate -m "aciklama"
alembic upgrade head
```

### 5. API'yi çalıştırma

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

- Swagger arayüzü: <http://localhost:8000/docs>
- Veritabanı bağlantı testi: <http://localhost:8000/saglik>

> **Windows'ta `DLL load failed ... Uygulama Denetimi ilkesi bu dosyayı engelledi` hatası:**
> Windows'un Akıllı Uygulama Denetimi, SQLAlchemy'nin derlenmiş hızlandırıcı modülünü engelliyor.
> SQLAlchemy bu modül olmadan da çalışır; komutlardan önce PowerShell'de şunu çalıştırın:
> `$env:DISABLE_SQLALCHEMY_CEXT_RUNTIME = "1"`

### Uç noktalar

| Yöntem | Adres | Açıklama |
|---|---|---|
| POST | `/auth/kayit` | Kayıt olur (`ad`, `e_posta`, `sifre` en az 8 karakter); token ve kullanıcıyı döndürür |
| POST | `/auth/giris` | Giriş yapar (`e_posta`, `sifre`); token ve kullanıcıyı döndürür |
| GET | `/auth/ben` | Token sahibinin bilgileri (`Authorization: Bearer <token>`) |
| POST | `/auth/sifre-sifirlama/kod` | E-postaya 6 haneli şifre sıfırlama kodu gönderir (`e_posta`) |
| POST | `/auth/sifre-sifirlama/dogrula` | Kodu doğrular (`e_posta`, `kod`) |
| POST | `/auth/sifre-sifirlama/yeni-sifre` | Kodla yeni şifre belirler (`e_posta`, `kod`, `yeni_sifre` en az 8 karakter) |
| GET | `/profil` | Giriş yapan kullanıcının profili (fotoğraf adresleri dahil) |
| PATCH | `/profil` | Kullanıcı adını (`kullanici_adi`, en az 2 karakter) ve/veya e-postayı (`e_posta`) günceller |
| PUT | `/profil/sifre` | Şifreyi değiştirir (`eski_sifre`, `yeni_sifre` en az 8 karakter) |
| POST | `/profil/profil-foto` | Profil fotoğrafı yükler (`multipart/form-data`, alan adı `foto`) |
| POST | `/profil/kapak-foto` | Kapak fotoğrafı yükler (`multipart/form-data`, alan adı `foto`) |
| GET | `/plans` | Kullanıcının planları; `?tarih=2026-11-03` ile yalnızca o gün |
| GET | `/plans/aylik?ay=2026-11` | Seçilen ayın tüm planları (aylık takvim için) |
| GET | `/plans/{id}` | Tek plan |
| POST | `/plans` | Plan ekler (`tarih`, `baslangic_saati`, `bitis_saati`, `baslik`, `aciklama`, `renk`, `tamamlandi`) |
| PUT | `/plans/{id}` | Planı günceller (tüm alanlar gönderilir; "Bitti" işareti de bununla) |
| DELETE | `/plans/{id}` | Planı siler |

**Şifre sıfırlama:** Kod 15 dakika geçerlidir ve bir kez kullanılır; veritabanında kodun kendisi
değil bcrypt özeti tutulur. 5 yanlış denemeden sonra kod geçersiz olur, yeni kod en erken 1 dakika
sonra istenebilir (429). Kayıtlı olmayan bir e-posta için de aynı yanıt döner; böylece hangi
adreslerin kayıtlı olduğu öğrenilemez.

**Profil:** Kullanıcı adı ve e-posta başka bir hesapta kullanılıyorsa 409 döner (kullanıcı adında
büyük/küçük harf fark etmez). Eski şifre yanlışsa 400 döner. Fotoğraflar en fazla 5 MB olabilir;
türü dosyanın ilk baytlarına bakılarak anlaşılır (JPEG, PNG, WebP), değilse 415 döner. Dosyalar
`api/uploads/` klasörüne rastgele adla kaydedilir (depoya gönderilmez) ve `/uploads/...` adresinden
okunur; yeni fotoğraf yüklenince eskisi silinir.

`/plans` uç noktaları giriş yapmış kullanıcı ister; herkes yalnızca kendi planlarını görür
(başkasının planına istek atılırsa 404 döner). Bitiş saati başlangıçtan sonra olmalı,
`renk` tasarımdaki dört renkten biri olmalıdır: `#B9CCF5`, `#FFD08A`, `#CFE3B4`, `#F6B79A`.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/gorev-gruplari?tarih=2026-11-03` | Günün görev grupları (adlılar, sonra grupsuz görevler) ve o haftanın "Haftalık yapılacaklar"ı, görevleriyle birlikte |
| GET | `/gorev-gruplari/{id}` | Tek grup |
| POST | `/gorev-gruplari` | Adı olan günlük grup açar (`tarih`, `ad`) |
| PUT | `/gorev-gruplari/{id}` | Grubun adını değiştirir (`ad`) |
| DELETE | `/gorev-gruplari/{id}` | Grubu görevleriyle birlikte siler |
| GET | `/gorevler/{id}` | Tek görev |
| POST | `/gorevler` | Görev ekler: `metin` + `grup_id`, ya da `metin` + `tarih` + `tur` (`gunluk`: grupsuz görev, `haftalik`: haftalık yapılacak) |
| PUT | `/gorevler/{id}` | Görevi günceller (`metin`, `tamamlandi`) |
| DELETE | `/gorevler/{id}` | Görevi siler |

Gruba bağlı olmayan görevler, o günün adsız (`ad` boş) grubunda tutulur; haftalık yapılacaklar
`tur = haftalik` olan, tarihi haftanın pazartesisi olan adsız grupta tutulur. Bu iki grup ilk görev
eklenince kendiliğinden açılır, son görev silinince kendiliğinden silinir.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/listeler?ay=2026-11` | Ayın listeleri öğeleriyle birlikte; İzlediklerim ve Okuduklarım ay ilk açılınca kendiliğinden oluşturulur |
| GET | `/listeler/{id}` | Tek liste |
| POST | `/listeler` | Yeni liste oluşturur (`ay`, `ad` en fazla 24 karakter, `renk`) |
| DELETE | `/listeler/{id}` | Listeyi öğeleriyle birlikte siler (İzlediklerim ve Okuduklarım silinemez) |
| POST | `/liste-ogeleri` | Listeye öğe ekler (`liste_id`, `baslik` en fazla 40 karakter) |
| DELETE | `/liste-ogeleri/{id}` | Öğeyi siler |
| GET | `/gunluk-notlar?tarih=2026-11-03` | Günün notu; not yazılmadıysa `null` |
| PUT | `/gunluk-notlar/{tarih}` | Günün notunu yazar ya da değiştirir (`metin`, en fazla 500 karakter) |
| DELETE | `/gunluk-notlar/{tarih}` | Günün notunu siler |

Listeler aya bağlıdır (`ay` = `2026-11`); aynı ayda aynı adla iki liste açılamaz (409).
`renk` tasarımdaki sekiz renkten biri olmalıdır: `#1B2A4A`, `#B8673A`, `#3E8E6B`, `#D9667F`,
`#4A7BD0`, `#D9A12B`, `#8B5CC9`, `#2AA7A7`. Her kullanıcının her güne en fazla bir notu olur.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/aliskanliklar` | Kullanıcının alışkanlıkları |
| GET | `/aliskanliklar/{id}` | Tek alışkanlık |
| POST | `/aliskanliklar` | Alışkanlık ekler (`emoji`, `ad` en fazla 40 karakter, `hedef` en az 1, `birim` isteğe bağlı) |
| PUT | `/aliskanliklar/{id}` | Alışkanlığı günceller (tüm alanlar gönderilir) |
| DELETE | `/aliskanliklar/{id}` | Alışkanlığı bütün günlük miktarlarıyla birlikte siler |
| GET | `/aliskanliklar/{id}/aylik?ay=2026-12` | Ayın her gününün miktarı ve ayın istatistikleri (aylık takvim için) |
| GET | `/aliskanlik-kayitlari?baslangic=2026-12-14&bitis=2026-12-20` | Aralıktaki günlük miktarlar (en fazla 62 gün) |
| PUT | `/aliskanlik-kayitlari/{aliskanlik_id}/{tarih}` | O günün miktarını yazar (`miktar`); 0 yazılınca kayıt silinir |

Her alışkanlığın her güne en fazla bir miktar kaydı olur; kaydı olmayan günün miktarı 0 sayılır.

**Aylık istatistikler** (`/aliskanliklar/{id}/aylik`): `hedef_tuttu` miktarın hedefe ulaştığı gün
sayısı, `gunluk_ortalama` sayılan günlerdeki ortalama miktar (bir ondalık), `en_uzun_seri` hedefin
art arda tutturulduğu en uzun gün dizisidir. Yalnızca ayın başından (alışkanlık ay içinde eklendiyse
eklendiği günden) bugüne kadarki günler sayılır; gelecek günler sayılmaz (`sayildi: false`).

**Yönetim (yalnızca `admin` rolü):** Yönetici olmayan kullanıcı bu uç noktalardan 403 alır. Rol
token'dan değil her istekte veritabanından okunur; rolü düşürülen kullanıcı hemen yetkisini kaybeder.

| Yöntem | Adres | Açıklama |
|---|---|---|
| GET | `/yonetim/kullanicilar` | Bütün kullanıcılar; `?ara=` ile ad, kullanıcı adı ya da e-postada arar |
| PATCH | `/yonetim/kullanicilar/{id}/rol` | Rolü değiştirir (`rol`: `admin` ya da `kullanici`) |
| DELETE | `/yonetim/kullanicilar/{id}` | Hesabı bütün verileri ve fotoğraflarıyla birlikte siler |

Yönetici kendi rolünü değiştiremez ve kendi hesabını buradan silemez (400); böylece en az bir
yönetici her zaman kalır.

Swagger'da korumalı uç noktaları denemek için girişte dönen `access_token` değerini
sağ üstteki **Authorize** butonuna yapıştırın.

**Roller:** Kayıt olan herkes `kullanici` rolüyle başlar. İlk yöneticiyi atamak için (sonrakiler
uygulamadaki Yönetim Paneli'nden atanabilir):

```bash
psql -U postgres -d quicktick -c "UPDATE kullanicilar SET rol = 'admin' WHERE e_posta = 'ornek@eposta.com';"
```

## Mobil uygulama (`mobile/`)

### 1. Paketleri indirme ve çalıştırma

```bash
cd mobile
flutter pub get
flutter devices        # bağlı emülatör / telefonları listeler
flutter run            # tek cihaz varsa onda açılır; birden fazlaysa: flutter run -d <cihaz-kimliği>
```

Uygulama açılmadan önce API'nin çalışıyor olması gerekir (yukarıdaki 5. adım).

### 2. API adresi

API adresi kodda `lib/servisler/api_servisi.dart` içindeki `apiAdresi` sabitidir ve çalıştırırken
`--dart-define=API_ADRESI=...` ile değiştirilir:

| Nerede çalışıyor | Komut |
|---|---|
| Android emülatörü | `flutter run` (varsayılan `http://10.0.2.2:8000`; emülatör bu adresle bilgisayara ulaşır) |
| USB ile bağlı telefon | `adb reverse tcp:8000 tcp:8000` ve `flutter run --dart-define=API_ADRESI=http://127.0.0.1:8000` |
| Aynı Wi-Fi'deki telefon | `flutter run --dart-define=API_ADRESI=http://192.168.1.20:8000` (bilgisayarın yerel IP adresi; `ipconfig` ile bakılır) |

Wi-Fi ile bağlanırken API `--host 0.0.0.0` ile çalışmalı ve Windows Güvenlik Duvarı 8000 numaralı
porta izin vermelidir.

### 3. Testler ve kod denetimi

```bash
flutter analyze   # kod denetimi
flutter test      # ekran, depo ve farklı ekran boyutu testleri (API gerekmez, sahte sunucu kullanılır)
```

`test/hafta9_test.dart`, uygulamayı 320×568'den 800×1280'e kadar beş ekran boyutunda ve büyük yazı
boyutunda (1,3×) açıp bütün sekmeleri gezer; bir yerde taşma olursa test başarısız olur.

### Hata durumları

- Sunucuya ulaşılamazsa sayfaların üstünde **"Bağlantı yok"** şeridi çıkar; şeritteki "Tekrar dene"
  sunucuyu yoklar, bağlantı gelince şerit kaybolur ve yüklenemeyen bölümler kendiliğinden yeniden istenir.
- Yüklenemeyen her bölümde (plan, yapılacak, alışkanlık, not, liste, kullanıcı listesi) hata mesajı
  ve "Tekrar dene" butonu görünür; kaydedilemeyen değişiklikler eski haline döner ve alttaki
  bildirimle söylenir.
- "Beni hatırla" ile açılışta sunucuya ulaşılamazsa "Sunucuya bağlanılamadı" ekranı açılır; kayıtlı
  oturum silinmez, "Tekrar dene" ile kaldığı yerden devam edilir.
- Boş listelerde açıklayıcı mesajlar gösterilir ("Bugün için plan yok.", "Henüz alışkanlık yok...",
  "Kullanıcı bulunamadı." gibi).

## Sorun giderme

| Sorun | Çözüm |
|---|---|
| Uygulamada "Sunucuya bağlanılamadı" | API çalışıyor mu (`http://localhost:8000/saglik`)? Gerçek cihazda `adb reverse` ya da doğru IP ile `--dart-define` verildi mi? |
| `alembic upgrade head` → `DATABASE_URL tanımlı değil` | `api/.env` dosyası yok ya da komut `api/` klasörünün dışında çalıştırıldı |
| `password authentication failed` | `.env` içindeki PostgreSQL şifresi yanlış |
| `relation "..." does not exist` | Migration'lar çalıştırılmadı: `alembic upgrade head` |
| Giriş yapınca 401 / sürekli çıkış | `.env` içindeki `JWT_GIZLI_ANAHTAR` değişti; eski token'lar geçersizdir, yeniden giriş yapın |
| Yönetim Paneli görünmüyor | Kullanıcının rolü `admin` değil (yukarıdaki `UPDATE` komutu) |

## Veritabanı tabloları

| Tablo | Durum |
|---|---|
| `kullanicilar` | ✅ 1. hafta (7. haftada `kod_deneme` sütunu) |
| `planlar` | ✅ 3. hafta |
| `gorev_gruplari`, `gorevler` | ✅ 5. hafta |
| `listeler`, `liste_ogeleri` | ✅ 6. hafta |
| `gunluk_notlar` | ✅ 6. hafta |
| `aliskanliklar`, `aliskanlik_kayitlari` | ✅ 8. hafta |

## Haftalık ilerleme

- **1. hafta:** Depo ve klasör yapısı, README taslağı; Flutter projesi, renkler ve yazı tipleri;
  Giriş ve Kayıt ol ekranları (form doğrulama); FastAPI iskeleti ve `.env` ile bağlantı ayarı;
  SQLAlchemy + Alembic kurulumu, `kullanicilar` tablosu ve ilk migration.
- **2. hafta:** Kayıt ve giriş uç noktaları (bcrypt ile şifre özeti, JWT, roller); Giriş ve Kayıt ol
  ekranlarının API'ye bağlanması, "Beni hatırla" ile token'ın saklanması; alt menü
  (Bugün, Takvim, +, Alışkanlıklar, Profil) ve ekranlar arası gezinme, Profil'den çıkış.
- **3. hafta:** `planlar` tablosu ve migration; Plan için tam CRUD uç noktaları (Pydantic doğrulama,
  kullanıcıya göre yetki); Ana sayfa: selamlama, gün kartı, API'den gelen "Gün planı" listesi,
  aşağı çekerek yenileme ve planı "Bitti" olarak işaretleme.
- **4. hafta:** Gün planı düzenleme modu (plan ekleme, saat / ad / açıklama düzenleme, silme);
  alt menüdeki + ile açılan "Genel ekleme" penceresi (şimdilik Gün planı: gün seçici, saatler, renk);
  alt menü Gün · Ay · Alışkanlıklar · Profil; günler arası geçiş (kaydırma — `PageView`,
  önceki/sonraki gün okları) ve günlük sayfa (gün kartının tam ekran hali).
- **5. hafta:** `gorev_gruplari` ve `gorevler` tabloları ve migration (haftalık gruplar ve gruba bağlı
  olmayan görevler dahil); görev grubu ve görev uç noktaları; gün kartında "Yapılacaklar" bölümü
  (gruplar, tamamlanan / toplam sayacı, ilerleme çubuğu, grupsuz görevler, "Haftalık yapılacaklar");
  düzenleme modunda grup ve görev ekleme, yeniden adlandırma ve silme; Genel ekleme penceresinde
  "Yapılacak" (gün, grup, yeni grup) ve "Haftalık yapılacak" (hafta) formları.
- **6. hafta:** Seçilen ayın planlarını getiren uç nokta (`/plans/aylik`); aylık takvim ekranı
  (`GridView` ile ay ızgarası, günlerde plan çubukları, aylar arasında kaydırma, güne dokununca
  Gün sekmesinin o günden açılması; günlük sayfadaki dört kareli buton aylık görünüme geçer);
  `listeler` ve `liste_ogeleri` tabloları ve migration; İzlediklerim, Okuduklarım ve "Yeni liste
  oluştur" (ad ve sekiz renkten biri), listelere öğe ekleme ve silme; `gunluk_notlar` tablosu,
  migration ve günlük not uç noktaları; gün kartında "Günlük not" bölümü (500 karakter sayacı,
  yazmaya ara verilince kendiliğinden kaydetme) ve Genel ekleme penceresinde "Günlük not" formu.
- **7. hafta:** Profil uç noktaları (kullanıcı adı ve e-posta güncelleme, şifre değiştirme, profil ve
  kapak fotoğrafı yükleme); şifre sıfırlama uç noktaları (6 haneli kod üretme, kodu e-postayla
  gönderme, kodu doğrulama, yeni şifre belirleme) ve `kod_deneme` migration'ı; Profil ayarları
  ekranı (kapak ve profil fotoğrafı, Kullanıcı Bilgileri, çıkış), Kullanıcı adı, E-posta ve Şifre
  değiştir sayfaları; `image_picker` ile fotoğraf seçme, sürükleyip yakınlaştırarak kırpma
  (profil 1:1, kapak 390:188) ve yükleme; Şifremi unuttum, Kodu gir ve Yeni şifre ekranları
  (doğrulamalı formlar). Gün sayfasındaki selamlama ve profil fotoğrafı kullanıcı adını ve
  yüklenen fotoğrafı gösterir.
- **8. hafta:** `aliskanliklar` ve `aliskanlik_kayitlari` tabloları ve migration (emoji, hedef,
  birim, günlük miktar); alışkanlık CRUD ve günlük miktar uç noktaları; yalnızca yöneticiye açık
  kullanıcı listeleme, rol değiştirme ve silme uç noktaları (rol kontrolü). Alışkanlıklar ekranı
  (bugünün miktarı için + / − ve sayı yazma, haftalık görünüm, düzenleme modunda emoji / ad / hedef /
  birim değiştirme, ekleme ve silme); Gün sayfasında Alışkanlıklar bölümü; Genel ekleme penceresinde
  "Alışkanlık" formu; yalnızca yöneticinin gördüğü Yönetim Paneli (arama, rol değiştirme, silme).
- **9. hafta:** Alışkanlığın aylık görünümü ve istatistikleri: uç nokta (`/aliskanliklar/{id}/aylik`:
  ayın günleri, hedef tuttu, günlük ortalama, en uzun seri) ve ekran (kartın altındaki okla açılan
  ayrıntı: ay adımlayıcı, istatistik kutuları, emojinin rengine göre boyanan aylık takvim).
  Hata durumları: "Bağlantı yok" şeridi ve bağlantı gelince yeniden yükleme, ortak hata / boş liste
  mesajları, açılışta "Sunucuya bağlanılamadı" ekranı. Farklı ekran boyutlarında test ve düzeltmeler
  (gün ve ay başlıklarındaki taşmalar, tablette içeriğin ortalanması). README'nin tamamlanması.
