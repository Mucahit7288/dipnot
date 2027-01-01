# Dipnot — Kullanıcı Yapılacaklar Listesi (Senin Kısmın)

Bu doküman, sen yokken tamamlanan **Faz 1 → Faz 6** geliştirme ve yerel doğrulama adımlarının ardından, yalnızca **senin hesabın / konsol erişimin / hukuki onayların** ile tamamlanması gereken manuel adımları adım adım listeler.

---

## 1. Git Uzak Depo (`origin`) ve Branch Durumu

> **Tamamlandı:** Her faz kendi branch'inde geliştirilip `main` içine `--no-ff` ile birleştirildi; `main` ve tüm faz branch'leri `origin` (GitHub) deposuna gönderildi.

Mevcut branch'leri görmek için:

```powershell
git branch -a
git log --graph --oneline -n 20
```

---

## 2. Firebase Kurulumu ve Bulut Senkronizasyonu (PRD §7 & §8)

Uygulama şu an cihaz içi kalıcı JSON deposuyla (`LocalJsonStore`) eksiksiz çalışır; Firebase kurulumunu yaptığında bulut senkronizasyonu ve hesap işlemleri otomatik devreye girer.

### 2.1. Firebase CLI Girişi ve Proje Oluşturma
*(PowerShell `.ps1` çalıştırma kısıtı varsa `cmd /c` veya `firebase` komutunu kullan.)*

```powershell
cmd /c "npx -y firebase-tools@latest login"
```

1. [Firebase Console](https://console.firebase.google.com/) üzerinden yeni bir proje oluştur (örn. `dipnot-prod`).
2. **Firestore Database** oluştur:
   - Konum: **`eur3` (Avrupa çok bölgeli)** veya **`europe-west3` (Frankfurt)** (KVKK / PRD §7 uyumu için).
   - Mod: **Production mode** (`firestore.rules` hazır!).
3. **Authentication** > **Sign-in method** bölümünden şu sağlayıcıları aç:
   - **Email/Password**
   - **Google** (Android için debug & release SHA-1 / SHA-256 parmak izlerini ekle)
   - **Apple** *(iOS yayını için App Store Yönergesi 4.8 gereği zorunlu)*

### 2.2. FlutterFire Yapılandırması (`google-services.json` & `firebase_options.dart`)

`android/app/build.gradle.kts` dosyası `google-services.json` eklendiğinde Google Services eklentisini otomatik uygulayacak şekilde hazırlandı.

```powershell
dart pub global activate flutterfire_cli
flutterfire configure --project=<SENIN_FIREBASE_PROJE_ID>
```

> [!NOTE]
> `flutterfire configure` sonrasında `lib/main.dart` içindeki `FirebaseBootstrap.tryInitialize()` çağrısına `options: DefaultFirebaseOptions.currentPlatform` parametresini geçebilirsin.

### 2.3. Security Rules, İndeksler, Cloud Function ve Hosting Dağıtımı

Projede hazır bulunan dosyalar:
- [firestore.rules](file:///c:/projeler/dipnot/firestore.rules)
- [firestore.indexes.json](file:///c:/projeler/dipnot/firestore.indexes.json)
- [firebase.json](file:///c:/projeler/dipnot/firebase.json)
- [functions/index.js](file:///c:/projeler/dipnot/functions/index.js) (`deleteAccount` callable fonksiyonu)
- [hosting/public/delete-account.html](file:///c:/projeler/dipnot/hosting/public/delete-account.html) & [hosting/public/kvkk.html](file:///c:/projeler/dipnot/hosting/public/kvkk.html)

Dağıtım adımları:

1. **Firebase Emülatör Testi (isteğe bağlı ama önerilen):**
   ```powershell
   cmd /c "npx -y firebase-tools@latest emulators:start --only auth,firestore,functions,hosting"
   ```
2. **Rules ve İndeksleri Yayınla:**
   ```powershell
   cmd /c "npx -y firebase-tools@latest use <SENIN_FIREBASE_PROJE_ID>"
   cmd /c "npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes"
   ```
3. **Cloud Functions (`deleteAccount`) İçin Blaze Plan & Bütçe Uyarısı:**
   - Firebase Console'da projeyi **Blaze (kullandıkça öde)** planına yükselt (küçük ölçekte ücretsiz kota içinde kalır).
   - Google Cloud Billing > **Budgets & alerts** altından örn. **5 USD** bütçe uyarısı tanımla.
   - Fonksiyon bağımlılıklarını yükleyip yayınla:
     ```powershell
     cd functions
     npm install
     cd ..
     cmd /c "npx -y firebase-tools@latest deploy --only functions,hosting"
     ```
4. **Google Play Veri Güvenliği Linki:**
   - Hosting yayınlandığında `https://<PROJE_ID>.web.app/delete-account.html` adresini kopyala ve Play Console > **Veri Güvenliği > Hesap silme URL'si** alanına yapıştır.
   - Ayrıca `hosting/public/delete-account.html` içindeki `destek@dipnot.app` e-postasını kendi destek e-postanla güncelle.

---

## 3. Gerçek Cihazda Doğrulanacak Donanım Özellikleri

Emülatör üzerinde kamera/mikrofon donanım kısıtları olabileceğinden aşağıdaki özellikleri kendi telefonunda kısa bir turda test etmeni öneririm:

1. **Kamera OCR (Faz 4):** Kitap sayfası çekip Türkçe tireleme temizliğinin (`alışkan-\nlıklar`) düzgün çalıştığını doğrula.
2. **Sesli Dikte (Faz 4):** Türkçe mikrofon izni verip hızlı dikteyi dene.
3. **Özel Bildirim & Alarm Sesleri ve Yeni Marka Logosu (Faz 3b / 5 / 6):**
   - `Ayarlar > Bildirimler & Özel Sesler` altından **5 bildirim + 5 alarm** Mixkit stüdyo sesini önizle ve **Test Bildirimi Gönder**'e basarak yeni `ic_stat_dipnot` durum çubuğu simgesini doğrula.
   - **Tam Ekran Alarmı Önizle** ile alarm ekranını test et.
   - Android 14+ cihazda **Tam Dakika Zamanlama** anahtarını ve telefon markana göre **Pil Optimizasyonu Rehberi** adımlarını kontrol et.
4. **Ana Ekran Widget'ı (Faz 6):**
   - `Ayarlar > Ana Ekran Widget'ı > Ana Ekrana Ekle` ile ana ekranına ekle; karttaki `+` butonunun doğrudan Hızlı Ekle'yi açtığını gör.

---

## 4. Mağazaya Çıkış (Google Play & App Store) Kontrol Listesi

1. **Hukukçu Onayı (PRD §8.3):** `lib/presentation/screens/kvkk_screen.dart` ve `hosting/public/kvkk.html` metinlerini 2024 KVKK yurt dışı aktarım hükümlerine göre bir hukukçuya incelet.
2. **Android Release İmzalama:**
   - Gradle `key.properties` okuma altyapısı ([build.gradle.kts](file:///c:/projeler/dipnot/android/app/build.gradle.kts)) ve şablon ([key.properties.example](file:///c:/projeler/dipnot/android/key.properties.example)) hazırlandı.
   - Kendi `.jks` keystore dosyanı üretip `android/key.properties` oluşturduğunda release derlemeleri otomatik olarak senin anahtarınla imzalanır.
   - `flutter build appbundle --release` ile `.aab` üret.
3. **Google Play Beyanları:**
   - **Data Safety (Veri Güvenliği):** Hesap silme web URL'sini ekle; analitiklerin varsayılan kapalı (opt-in) olduğunu belirt.
   - **Android 14+ `USE_FULL_SCREEN_INTENT`:** Play Store'da yalnızca tam ekran alarm V1.1'de açılacaksa ilgili izin beyanını doldur (veya V1 yayınında sadece standart bildirim tercih ediyorsan Manifest'ten `USE_FULL_SCREEN_INTENT` satırını V1.1'e kadar çıkar).
4. **iOS Yayını (macOS / Xcode üzerinden):**
   - `ios/Runner/Info.plist` izin (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`) ve gizlilik (`FirebaseAnalyticsCollectionEnabled = NO`, `FirebaseCrashlyticsCollectionEnabled = NO`) anahtarları eklendi.
   - Sign in with Apple capability'sini Xcode'da aç ve `functions/index.js` içindeki `deleteAccount` fonksiyonuna gerekiyorsa Apple `/auth/revoke` adımı için Secret Manager anahtarını bağla (PRD §8.2).
   - App Store Connect **Privacy Labels** formunu doldur ve mağaza ekran görüntülerini hazırla.
