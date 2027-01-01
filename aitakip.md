# Dipnot — Arayüz Yeniden Tasarımı İlerleme Takibi (`aitakip.md`)

**Branch:** `feat/ui-redesign-editorial-v2`
**Başlangıç:** 2026-12-31

## Faz Durum Özeti
- [x] **Faz 0 — Şartname & Canlı Takipçi:** `PROJECT_SPEC.md` ve `aitakip.md` oluşturuldu.
- [x] **Faz 1 — Canlı Mobil Referans Analizi:**
  - `https://uitop.design/case-studies/relounge-mobile` (ReLounge — split-row kartlar, hairline ayırıcılar, Açık/Koyu parite).
  - `https://dribbble.com/shots/28027120-Mental-Wellness-Mood-Tracking-App-UI-UX-Design` (Mollu — 7 günlük şerit, 2 sütunlu Bento KPI, kapsül alt navigasyon & pill CTA'lar).
- [x] **Faz 2 — Referans Destekli Tasarım Önerisi & Onay:** Kullanıcı tarafından onaylandı (`onaylıyorum`).
- [x] **Faz 3 — Tasarım Sistemi & Ekranların Baştan Tasarlanması:**
  - [x] `lib/core/design/design_config.dart` oluşturuldu.
  - [x] `lib/core/theme/app_colors.dart` ve `lib/core/theme/app_theme.dart` güncellendi.
  - [x] `lib/presentation/widgets/dipnot_ui_kit.dart` oluşturuldu.
  - [x] `lib/presentation/shell/app_shell.dart` yüzer kapsül dock + dairesel FAB ile yenilendi (bottom fade scrim + `excludeSemantics: true`).
  - [x] `today_screen.dart` & `review_card_deck.dart` yenilendi (eşit yükseklikte Bento kartlar + düz sol vurgu çizgisi).
  - [x] `library_screen.dart`, `note_card.dart`, `source_detail_screen.dart`, `note_detail_screen.dart` yenilendi.
  - [x] `settings_screen.dart`, `home_widget_preview_card.dart`, `quick_capture_sheet.dart` yenilendi (tüm 9 alt panelde `useRootNavigator: true`).
- [x] **Faz 4 — Test, Derleme & Canlı Emülatör Doğrulaması:**
  - [x] `test/presentation/ui_redesign_v2_test.dart` eklendi.
  - [x] `flutter analyze --no-pub`: `No issues found!`.
  - [x] `flutter test --no-pub`: **43 / 43 geçti** (Light/Dark/2.0x A11y dahil).
  - [x] `flutter build apk --debug`: Başarılı (`build\app\outputs\flutter-apk\app-debug.apk`).
  - [x] Android emülatör (`leita_api34`) Açık & Koyu tema ekran görüntüleri incelendi, `logcat` sıfır çökme.
  - [x] `feat/ui-redesign-editorial-v2` branch'i `main` içine `--no-ff` ile birleştirildi.
- [x] **Faz 5 — Mixkit Stüdyo Ses Yükseltmesi (`feat/audio-upgrade-mixkit-studio-sounds`):**
  - [x] 10 adet telifsiz Mixkit `.wav` stüdyo sesi indirildi, 44.1kHz 16-bit PCM mono WAV formatına `-1 dBFS` tepe normalizasyonu ve 5ms yumuşak giriş/çıkış ile dönüştürüldü (`assets/sounds/` & `android/app/src/main/res/raw/`).
  - [x] `SoundCatalog` 5 bildirim + 5 melodik alarm sesine yükseltildi, `durationLabel` eklendi.
  - [x] `SoundPickerSheet` Editorial v2 tasarımına taşındı (`isScrollControlled: true`, kaydırılabilir liste, süre kapsülü, seçili kenarlık vurgusu).
  - [x] `test/domain/notification_plan_builder_test.dart` 5+5 sayı ve `RIFF/WAVE` başlık doğrulamasıyla güncellendi.
  - [x] `flutter analyze --no-pub` (0 sorun), `flutter test --no-pub` (**43 / 43 geçti**), `flutter build apk --debug` (başarılı).
  - [x] Emülatörde (`leita_api34`) koyu mod `SoundPickerSheet`, `Ayarlar` ve cilalı açık mod `Bugün` ekran görüntüleriyle canlı doğrulandı.
- [x] **Faz 6 — Marka İkonları, Açılış Ekranı & Bildirim Logosu (`feat/brand-icons-splash-and-notifications`):**
  - [x] Dipnot Editorial v2 marka amblemi (yer imi + dipnot çizgileri ve nokta, `#9E4728` terracotta & `#FAF7F2` krem) oluşturuldu.
  - [x] Android Adaptive Icon (`ic_launcher_background.xml`, `ic_launcher_foreground.xml`, Android 13+ `ic_launcher_monochrome.xml`), `mipmap-anydpi-v26/ic_launcher{,_round}.xml` ve 5 yoğunlukta eski raster PNG'ler üretildi.
  - [x] Açık (`#F8F4EC`) ve Koyu (`#12110F`) açılış (splash) ekranları ile Android 12+ `values-v31` / `values-night-v31` `LaunchTheme` eklendi.
  - [x] Saf beyaz monokrom bildirim simgesi (`ic_stat_dipnot.xml`) oluşturuldu, R8 `keep.xml`, `AndroidManifest.xml` ve `NotificationPlannerService` içine `#9E4728` vurgu rengiyle bağlandı.
  - [x] Ana ekran widget başlığına `ic_dipnot_mark_accent.xml` eklendi; iOS `AppIcon.appiconset` (15 dosya, opak) ve `LaunchImage.imageset` (3 dosya) güncellendi.
  - [x] `test/branding_assets_test.dart` eklendi; `flutter analyze --no-pub` (0 sorun), `flutter test --no-pub` (**48 / 48 geçti**), `flutter build apk --release` (`99.8 MB`) doğrulandı.

## Yakalanan & Düzeltilen Gerçek Mobil Hatalar
1. `dateKeyFromDate` → `dateKey` çağrısı (`dipnot_ui_kit.dart`).
2. `StatefulShellRoute` içinden açılan 9 modal bottom sheet'te `useRootNavigator: true` eksikliği (yüzer kapsül dock arkasında kalma riski tamamen giderildi).
3. `HabitHeatmapCalendar` legend satırının dar (`342px`) genişlikte taşması (`Row` → `Wrap`).
4. `DropdownButtonFormField` `isExpanded: true` eksikliği (`edit_note_sheet.dart`, `quick_capture_sheet.dart`).
5. Görsel emülatör incelemesi cilaları:
   - `TodayScreen` Bento KPI kartlarına `IntrinsicHeight` ile eşit yükseklik.
   - Yorum kutularındaki kavisli kenar çizgisi yerine `ClipRRect` + düz dikey vurgu çubuğu (`review_card_deck.dart`, `note_card.dart`, `note_detail_screen.dart`).
   - Yüzer kapsül dock altına yumuşak dikey fade scrim (`app_shell.dart`).
   - TalkBack çift etiket tekrarı (`excludeSemantics: true`).

## Kararlar & Notlar
- **Anti-slop:** Bento KPI ve 7 günlük şerit tamamen gerçek `NoteRepository` / `TaskRepository` verisinden hesaplanır.
- **Test sözleşmeleri:** `find.byType(FloatingActionButton)`, `find.text('Bugün' | 'Kütüphane' | 'Ayarlar')`, `SettingsScreen` tek dikey `ListView`, ve tüm mevcut `Key(...)` değerleri korundu.
- **Erişilebilirlik:** `textSecondary` hem açık (`#5E574E`) hem koyu (`#AEA69B`) temada WCAG AA+ (>= 5.8:1) kontrast sağlar; tüm dokunmatik alanlar >= `48×48dp`; `2.0x` yazı ölçeğinde sıfır taşma doğrulandı.
- **Mobbin MCP notu:** Mobbin MCP ücretli plan gerektirdiği için canlı vitrin siteleri (`uitop.design` ve `dribbble.com`) doğrudan tarayıcıda incelendi.
