# Dipnot — UI/UX Redesign Specification (Editorial v2)

## 1. Marka Kimliği & Hedef Kitle
- **Ürün Adı:** Dipnot (`com.leita.dipnot`)
- **Amaç:** Kitap alıntıları/notları, Leitner aralıklı tekrar (B1–B6), günlük görev ve alışkanlık hatırlatıcıları, özel bildirim/alarm sesleri ve ana ekran widget'ını tek bir sakin, okuma odaklı mobil deneyimde birleştirmek.
- **Hedef Kitle:** Okuduklarını kalıcı bilgiye ve günlük alışkanlığa dönüştürmek isteyen Türkçe konuşan okurlar.
- **Tasarım İlkesi:** *Editoryal Kitap & Sakin Ritim* — gürültülü gölgeler, sahte istatistikler veya yapay süslemeler yerine sıcak parşömen/obsidiyen yüzey katmanları, ince `1px` ayırıcı çizgiler (hairlines), güçlü serif/sans tipografi kontrastı ve başparmak dostu kapsül etkileşimler.

## 2. Faz 1 — Canlı Mobil Referans Analizi
1. **ReLounge — Mobile App Case Study** (`https://uitop.design/case-studies/relounge-mobile`)
   - *Alınan teknikler:*
     - Ağır gölge yerine pastel/yumuşak yüzey tonları ve ince `1px` çizgiler.
     - Görev/program satırlarında saat/tarih bloğunu görev başlığından ayıran **dikey hairline ayırıcılı split-row kartlar**.
     - Net **Açık / Koyu tema paritesi** ve sade üst başlık + tek yardımcı ikon düzeni.
2. **Mollu — Daily Check-in & Wellness App** (`https://dribbble.com/shots/28027120-Mental-Wellness-Mood-Tracking-App-UI-UX-Design`)
   - *Alınan teknikler:*
     - Ekranın üst bölümünde **7 günlük ritim şeridi (`Pzt`–`Paz`)** (aktif gün dolu daire, tamamlanan geçmiş günler yumuşak halka).
     - Ana kartın altında dengeli **2 sütunlu Bento KPI ızgarası** (`20px` yuvarlatılmış yüzey, tabular rakam, durum kapsülü).
     - **Yüzer kapsül alt navigasyon**, tam yuvarlak (`999px`) birincil CTA düğmeleri ve alt üçte birlik başparmak ergonomisi.

## 3. Renk Token'ları (WCAG AA+ Kontrast)
Tek kaynak: `lib/core/theme/app_colors.dart`

| Token | Açık (Sıcak Parşömen) | Koyu (Sıcak Obsidiyen) | Kullanım |
| --- | --- | --- | --- |
| `background` | `#F8F4EC` | `#12110F` | Ana ekran tuvali |
| `cardSurface` | `#FFFCF7` | `#1C1A17` | Yükseltilmiş kart, dock ve sheet yüzeyi |
| `secondarySurface` | `#EFE8DC` | `#26231F` | Bento yüzey, aktif sekme kapsülü, girdi dolgusu |
| `textPrimary` | `#1B1916` | `#F4EFE6` | Ana başlıklar, alıntılar ve birincil metin |
| `textSecondary` | `#5E574E` | `#AEA69B` | İkincil açıklamalar ve meta veriler (AA+ >= 5.8:1) |
| `accent` | `#9E4728` | `#E08E57` | Birincil CTA, aktif sekme, terracotta vurgu |
| `onAccent` | `#FFFFFF` | `#141210` | Vurgu dolgulu elemanlar üzerindeki metin/ikon |
| `success` | `#2D6A4A` | `#63B082` | Tamamlama, seri ve başarı durumu |
| `borderSubtle` | `#E3DACB` | `#332F29` | İnce `1px` kart ve split-row ayırıcı çizgileri |

## 4. Tipografi Hiyerarşisi
- **Editoryal Serif (`Newsreader`, fallback `Georgia, serif`):**
  - `AppTheme.editorialDisplayStyle`: Ekran başlıkları, editoryal vurgular ve *italik* meta/kaynak vurguları.
  - `AppTheme.quoteStyle`: Kartlardaki ve detay sayfasındaki kitap alıntıları (`height: 1.48–1.55`).
- **Arayüz Sans (`Plus Jakarta Sans`, fallback `Roboto, sans-serif`):**
  - Düğmeler, sekmeler, etiketler, giriş alanları, görev başlıkları ve tabular rakamlar (`FontFeature.tabularFigures()`).

## 5. Tek Merkez Tasarım Konfigürasyonu & Hareket Kuralları
Tek kaynak: `lib/core/design/design_config.dart`
- Köşe yarıçapları: `cardRadius = 22`, `bentoRadius = 20`, `inputRadius = 16`, `sheetRadius = 28`, `pillRadius = 999`.
- Hairline kalınlığı: `1.0`.
- Hareket:
  - Basma geri bildirimi: `scale 0.97`, `140ms`, `Curves.easeOutCubic` + isteğe bağlı `HapticFeedback.selectionClick()`.
  - Sekme/durum geçişleri: `240ms`, `Curves.easeOutCubic`.
  - Kart kaydırma: `260ms`, hafif açı ve renk geri bildirimi.

## 6. Ekran & Navigasyon Mimarisi
- **Alt Dock (`AppShell`):**
  - Alt güvenli alanda yüzer kapsül dock (`Bugün` · `Kütüphane` · `Ayarlar`) + sağda dairesel terracotta `FloatingActionButton` (`+` Hızlı Ekle).
  - Tüm kaydırılabilir ekranlarda alt padding `112dp`.
- **Bugün (`TodayScreen` + `ReviewCardDeck`):**
  - `DipnotEditorialHeader` (tarih üst yazısı, `Bugün` serif başlık, sağda hızlı tema değiştirme butonu).
  - `DipnotWeekRhythmStrip` (gerçek tekrar ve alışkanlık tamamlamalarından hesaplanan `Pzt`–`Paz` ritim şeridi).
  - 2 sütunlu Bento KPI kartları (*Bugünkü Tekrar*, *Aktif Görevler*).
  - Katmanlı kaydırılabilir alıntı destesi + kapsül `Tekrar Göster` / dairesel dönüştürme / `Hatırladım` aksiyonları.
  - Dikey hairline ayırıcılı `DipnotSplitTaskRow` görev/alışkanlık satırları.
- **Kütüphane (`LibraryScreen`, `SourceDetailScreen`, `NoteDetailScreen`):**
  - `DipnotEditorialHeader`, kapsül arama alanı, WCAG AA kontrastlı `#etiket` filtre çipleri, kapsül `Kaynaklar / Arşiv` segmentli geçişi, kitap sırtı renkli raf kartları ve okuma odaklı editoryal not detay ekranı.
- **Alarmlar & Ayarlar (`SettingsScreen`) & Alt Paneller:**
  - Tek dikey `ListView` yapısında gruplanmış `22px` ayar kartları, split-row hatırlatıcı satırları, rafine `HomeWidgetPreviewCard` ve `28px` üst köşe yuvarlatmalı `QuickCaptureSheet` / `TaskDetailSheet` / `EditNoteSheet` / `SoundPickerSheet`.

## 7. Klasör Yapısı (UI Katmanı)
- `lib/core/design/design_config.dart` — merkezi tasarım sabitleri ve animasyon süreleri.
- `lib/core/theme/app_colors.dart` — açık/koyu `DipnotColors` token'ları.
- `lib/core/theme/app_theme.dart` — Material 3 tema ve tipografi tanımları.
- `lib/presentation/widgets/dipnot_ui_kit.dart` — yeniden kullanılabilir editoryal UI bileşenleri.
- `lib/presentation/shell/app_shell.dart` — yüzer kapsül dock + dairesel `+` FAB.
- `lib/presentation/screens/*.dart` & `lib/presentation/widgets/*.dart` — ekran ve alt panel uygulamaları.

## 8. Doğrulama & Yayın Kriterleri
- `flutter analyze`: `0` sorun.
- `flutter test`: Mevcut 42 test + yeni `ui_redesign_v2_test.dart` testleri (WCAG AA kontrast, dokunma hedefi, `2.0x` yazı ölçeği dahil) %100 geçmeli.
- `flutter build apk --debug`: Başarılı.
- Android emülatör (`leita_api34`) üzerinde Açık ve Koyu tema ekran görüntüleriyle canlı görsel kontrol ve `logcat` sıfır çökme doğrulaması.

## 9. Ses Sistemi (Mixkit Stüdyo Ses Efekti Yükseltmesi)
Tek kaynak: `lib/core/audio/sound_catalog.dart` · Depo: `assets/sounds/` ve `android/app/src/main/res/raw/` (tümü 44.1kHz 16-bit PCM mono WAV, `-1 dBFS` normalizasyonlu, tıklama önleyici 5ms fade).
- **Bildirim Sesleri (5 adet):** *Sayfa Çevirme Çanı* (`1107`), *Sakin Kitap Zili* (`3109`), *Yükselen Çanlar* (`938`), *Pozitif Tını* (`951`), *Başarı Zili* (`600`).
- **Alarm Sesleri (5 adet):** *Gün Doğumu Melodisi* (`1003`), *Huzurlu Arp Akışı* (`2628`), *Klasik Melodik Saat* (`1058`), *Nazik Çan Alarmı* (`940`), *Sabah Flütü* (`2310`).
