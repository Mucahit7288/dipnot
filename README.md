# Dipnot

> **Editorial Book Notes, Spaced Repetition & Habit Capture** · Built with **Flutter**, **Riverpod**, and **go_router**.

## English Summary

**Dipnot** is an **offline-first** Flutter mobile app that captures book highlights and memorable quotes, keeps them alive with a **Leitner spaced-repetition engine**, and turns ideas into actionable **habits and daily tasks** with one tap.

### Key Highlights
- **Structured Reading Capture:** Quick-capture modal (`+`) to store quotes, page notes, and reflections linked cleanly to source books.
- **Leitner Spaced-Repetition Engine:** Resurfaces saved notes on proven review intervals so insights move from passive reading into lasting recall.
- **Note-to-Habit / Task Conversion:** Transforms meaningful passages directly into daily tasks and streak-tracked habits.
- **WCAG AA+ Warm Editorial UI:** Custom light/dark editorial typography, 3-tab `go_router` shell (`Today`, `Library`, `Settings`), and Turkish-aware search normalization.
- **Architecture & Stack:** Layered clean architecture (`core/`, `data/`, `domain/`, `presentation/`) using `Flutter`, `Dart`, `Riverpod`, `go_router`, and an offline-first repository interface ready for Firebase/Firestore sync.

> **License / Usage Notice:** Source-available for portfolio review and engineering evaluation — **All rights reserved**. Please do not redistribute or republish commercially without permission.

---

## Türkçe Detay

# Dipnot

Okuduğun kitaplardan aldığın notları ve güzel sözleri yakalayan, aralıklı tekrarla (Leitner) zihninde canlı tutan ve tek dokunuşla görev/alışkanlığa dönüştüren Flutter mobil uygulaması.

**"Yakala → Aralıklı Tekrarla Zihninde Canlı Tut → Tek Dokunuşla Aksiyona Çevir."**

---

## Tamamlanan Fazlar & Özellikler

- **Faz 1 — İskelet, Kalıcı Depo & Firebase Altyapısı (`feat/phase1-local-persistence-and-firebase`)**
  - Atomik cihaz içi JSON kalıcılığı (`LocalJsonStore`), `DemoSeed`, Türkçe büyük/küçük harf ve aksan katlamalı arama (`InMemoryNoteSearchIndex`)
  - Cloud Firestore veri eşleyicileri (`serverTimestamp()`, içerik boşaltan tombstone, devam ettirilebilir `pendingDelete` kaynak silme, offline-safe `WriteBatch` alışkanlık tamamlama), `DeltaSyncService`, `AuthScreen`, `firestore.rules`, `firestore.indexes.json`, `functions/index.js` (`deleteAccount`), `hosting/public/`
- **Faz 2 — Leitner Kartları & Kütüphane UX (`feat/phase2-leitner-today-and-library-ux`)**
  - Kaydırılabilir editoryal tekrar destesi (`ReviewCardDeck`), günlük ilerleme çubuğu, Geri Al (Undo) snackbar'ı, `EditNoteSheet`, `NoteDetailScreen` bağlı görevler, kitap sırtı renk paleti (`source_colors.dart`) ve `#etiket` filtreleme çubuğu
- **Faz 3a — Görev, Alışkanlık & 60 Günlük Geçmiş (`feat/phase3a-tasks-habits-and-history`)**
  - 60 günlük alışkanlık ısı haritası (`HabitHeatmapCalendar`), `TaskDetailSheet`, gecikme rozeti (`Gecikti`), tek seferlik tarih/saat hatırlatıcıları ve Ayarlar sekmesinde yaklaşan hatırlatıcılar paneli
- **Faz 3b — Bildirim Planlayıcı & Özel Sesler (`feat/phase3b-notifications-and-custom-sounds`)**
  - Saf `NotificationPlanBuilder` (7 günlük özet, tekrarlayan alışkanlıklar, iOS 64 slot bütçesi) ve ses anahtarlı Android kanallarıyla `NotificationPlannerService`
  - 6 adet özel sentezlenmiş bildirim & alarm sesi (`assets/sounds/` + `android/app/src/main/res/raw/`), bağlamsal izin akışı, Android 14+ tam dakika izni & pil optimizasyonu rehberi
- **Faz 4 — Çoklu Yakalama (`feat/phase4-ocr-and-voice-capture`)**
  - Cihaz içi Google ML Kit kamera/galeri OCR + Türkçe satır sonu tireleme temizleyici (`cleanOcrText`), `tr_TR` canlı sesli dikte
- **Faz 5 — Dışa Aktarma, Gizlilik & Erişilebilirlik (`feat/phase5-export-privacy-and-a11y`)**
  - JSON tam yedek dışa/içe aktarma & Markdown (`.md`) dışa aktarma, paylaşma/kopyalama
  - Varsayılan kapalı (opt-in) gizlilik dostu analitik (`AnalyticsService`), `KvkkScreen`, kalıcı veri/hesap silme akışı, tam WCAG AA & erişilebilirlik denetimi
- **Faz 6 — V1.1 Tam Ekran Alarm & V2 Ana Ekran Widget'ı (`feat/phase6-fullscreen-alarm-and-home-widget`)**
  - Sıcak koyu editoryal `AlarmRingingScreen` (`/alarm/:taskId`), nabız animasyonu, döngülü alarm sesi, 5/10 dk erteleme ve tamamlama
  - Yerel Android Ana Ekran Widget'ı (`DipnotWidgetProvider.kt`, `dipnot://today` ve `dipnot://capture` derin bağlantıları) + Ayarlar'da canlı önizleme

---

## Klasör Yapısı

```text
lib/
├── core/
│   ├── analytics/     # Varsayılan kapalı (opt-in) 5 olaylı analitik servisi
│   ├── audio/         # Özel bildirim ve alarm ses kataloğu + önizleme
│   ├── firebase/      # Güvenli Firebase başlatma sarmalayıcısı
│   ├── router/        # go_router 3 sekmeli shell, /auth, /kvkk, /alarm/:taskId
│   ├── theme/         # WCAG AA+ Sıcak Editoryal açık/koyu tema & kitap sırtı renkleri
│   └── utils/         # logicalDate takvim yardımcıları, Türkçe normalizasyon, OCR temizleyici
├── data/
│   ├── auth/          # Firebase Auth ve hesap silme servisi
│   ├── capture/       # ML Kit OCR ve tr_TR sesli dikte servisleri
│   ├── demo/          # Örnek kitap notları ve alışkanlıklar
│   ├── firestore/     # Firestore repositories, mappers ve DeltaSyncService
│   ├── in_memory/     # Çevrimdışı bellek deposu
│   ├── local/         # Atomik JSON kalıcı yerel depo (LocalJsonStore)
│   ├── notifications/ # Yerel bildirim planlayıcısı (flutter_local_notifications)
│   └── widget/        # Android ana ekran widget senkronizasyonu (home_widget)
├── domain/
│   ├── models/        # Source, Note, Task, TaskCompletion, UserSettings
│   ├── repositories/  # Soyut depo arayüzleri
│   └── services/      # Leitner, görev/seri, NoteSearchIndex, NotificationPlanBuilder, Export/Import
└── presentation/
    ├── providers/     # Riverpod durum yönetimi
    ├── screens/       # Today, Library, SourceDetail, NoteDetail, Settings, Auth, KVKK, AlarmRinging
    ├── shell/         # 3 sekmeli alt menü + Hızlı Yakala (+)
    └── widgets/       # ReviewCardDeck, HabitHeatmapCalendar, QuickCapture, OCR, SoundPicker, WidgetPreview
```

---

## Komutlar

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Manuel kurulum, Firebase dağıtımı ve mağaza çıkışı adımları için: [docs/USER_NEXT_STEPS.md](file:///c:/projeler/dipnot/docs/USER_NEXT_STEPS.md) · Ürün gereksinimleri için: [docs/prd.md](file:///c:/projeler/dipnot/docs/prd.md)
