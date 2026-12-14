# Dipnot

Okuduğun kitaplardan aldığın notları ve güzel sözleri yakalayan, aralıklı tekrarla zihninde canlı tutan ve tek dokunuşla görev/alışkanlığa dönüştüren Flutter mobil uygulaması.

## Mimari ve Klasör Yapısı

```text
lib/
├── core/
│   ├── router/        # go_router 3 sekmeli shell ve alt rotalar
│   ├── theme/         # WCAG AA+ Sıcak Editoryal açık/koyu tema ve tipografi
│   └── utils/         # logicalDate takvim yardımcıları, Türkçe arama normalizasyonu
├── data/
│   └── in_memory/     # Faz 1 offline-first geliştirme deposu (Firestore uyumlu arayüz)
├── domain/
│   ├── models/        # Source, Note, Task, UserSettings
│   ├── repositories/  # Soyut depo arayüzleri
│   └── services/      # Leitner motoru, görev/seri motoru, NoteSearchIndex
├── presentation/
│   ├── providers/     # Riverpod durum yönetimi
│   ├── screens/       # Bugün, Kütüphane, Kaynak/Not Detay, Ayarlar
│   ├── shell/         # 3 sekmeli alt menü + Hızlı Yakala (+)
│   └── widgets/       # Ortak bileşenler ve Hızlı Yakala alt sayfası
├── app.dart
└── main.dart
docs/
└── prd.md             # Ürün Gereksinimleri ve Tasarım Dokümanı (v1.4)
```

## Komutlar

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
