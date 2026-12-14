# Dipnot — Ürün Gereksinimleri ve Tasarım Dokümanı (PRD v1.4)

> [!NOTE]
> **v1.4 (Faz 1'e hazır):** Dördüncü incelemede çıkan senkronizasyon, silme, bildirim izni, hesap silme ve gizlilik eksikleri kapatıldı. Tam ekran alarm V1.1'e taşındı, Faz 5 yalnızca "mağazaya çıkış" fazı oldu. Değişiklik listesi [bölüm 12](#12-sürüm-notları-v13--v14)'de.

---

## 1. Ürün Vizyonu ve Adı

- **Uygulama Adı:** **Dipnot** (kesinleşti)
- **Çözülen Problem:** *Atomik Alışkanlıklar* gibi kitapları okurken altı çizilen fikirler ve güzel sözler klasik not uygulamalarında unutuluyor. Bilgi günlük hayata temas etmediği için davranışa dönüşmüyor.
- **Temel Değer Önerisi:** **"Yakala → Aralıklı Tekrarla Zihninde Canlı Tut → Tek Dokunuşla Aksiyona Çevir."**
  - Örnek: *"2 Dakika Kuralı"* notunu saniyeler içinde yakalarsın; uygulama bunu aralıklı tekrarla karşına çıkarır, istersen tek dokunuşla her akşam 21:00'de hatırlatan bir alışkanlığa çevirirsin.

---

## 2. Alınan Tasarım Kararları Özeti

| Alan | Karar |
| :--- | :--- |
| **Ana Kimlik** | Bilgi & Hatırlatma odaklı; görev ve alışkanlık bunun üzerinde hafif bir aksiyon katmanı |
| **Platform** | Flutter (Android & iOS) |
| **Unutmama Mekaniği** | Hibrit: Aralıklı Tekrar (Leitner) + manuel hatırlatıcı |
| **Görev & Alışkanlık** | Nottan tek tıkla tek seferlik görev veya alışkanlık + bağımsız hızlı görevler; proje panosu yok |
| **Bildirim & Alarm** | V1'de standart yerel bildirim (Faz 3b). Tam ekran Android alarmı ve iOS `Time-Sensitive` **V1.1**'de |
| **Yakalama** | Metin + Kamera OCR (cihaz içi) + Sesli Dikte |
| **Veri** | Offline-first: Firebase Auth + Cloud Firestore (çevrimdışı önbellek) + yerel arama indeksi |
| **Navigasyon** | 3 sekme (Bugün, Kütüphane, Alarmlar & Ayarlar) + her ekrandan `+` |
| **AI** | V1'de yok; V2'ye açık mimari |
| **Görsel Tarz & Dil** | Sıcak editoryal (açık + koyu mod), Türkçe varsayılan |

---

## 3. Kullanılabilirlik İlkeleri

1. **Tek baskın omurga (Bilgi → Aksiyon):** Alt görev ağacı, Kanban, öncelik matrisi, uzun form yok.
2. **Sürtünmesiz yakalama:** Not kaydetmek en fazla 2–3 dokunuş. Son kullanılan kaynak ön seçili gelir.
3. **Günlük bilişsel yük sınırı:** Günde varsayılan en fazla **5 hatırlama kartı**.
4. **Bağlamını kaybetmeyen görevler:** Nottan türeyen görevin altında kaynak notun bir satırlık özeti (`linkedNotePreview`) durur; not silinse bile kalır.

---

## 4. Uçtan Uca Kullanıcı Akışı

```mermaid
flowchart TD
    A["Hızlı Ekle (+)"] --> B1["Metin Yaz"]
    A --> B2["Kamera OCR (Sayfa Tara)"]
    A --> B3["Sesli Dikte"]
    A --> B4["Hızlı Görev / Hatırlatıcı"]

    B1 --> C["Not Kaydedildi (Kütüphane + Tekrar Kuyruğu)"]
    B2 --> C
    B3 --> C

    C --> P{"İlk not mu?"}
    P -- "Evet" --> PR["Bağlamlı Bildirim İzni İsteği"]
    P -- "Hayır" --> D
    PR --> D["Bugün: Günün Hatırlama Kartları"]

    D --> E1["Hatırladım (+1 Basamak)"]
    D --> E2["Tekrar Göster (2 Basamak Geri, En Az B1)"]
    D --> E3["Aksiyona Çevir (Görev / Alışkanlık)"]

    E3 --> F["Bugün: Görev ve Alışkanlıklar"]
    B4 --> F

    F --> G{"Bildirim Seviyesi"}
    G -- "Standart (V1)" --> H1["Yerel Bildirim"]
    G -- "Alarm (V1.1)" --> H2["Android Tam Ekran / iOS Time-Sensitive"]
```

---

## 5. Ekran Mimarisi (3 Sekme + Hızlı Yakala)

### Sekme 1: Bugün
- **Günün Hatırlama Kartları:** Zamanı gelmiş notlar editoryal kartlar halinde; aksiyonlar **Hatırladım**, **Tekrar Göster**, **Göreve/Alışkanlığa Çevir**. Backlog varsa *"+5 kart daha göster"*.
- **Bugünün Görev & Alışkanlıkları:** Bugüne düşen alışkanlıklar (bkz. 7.3) seri sayısıyla, açık tek seferlik görevler (gecikenler dahil) ve bugün tamamlananlar.
- **Bildirim izni kapalıysa:** Üstte bir kez gösterilen, kapatılabilir bilgi şeridi (bkz. 6.3).

### Sekme 2: Kütüphane
- **Kaynak rafları:** Notlar kaynağa göre gruplanır. Sistem kaynağı **Genel Alıntılar** en üstte ve silinemez. Silinmesi süren (`pendingDelete` dolu) kaynaklar gizlenir.
- **Yerel arama:** Türkçe büyük/küçük harf duyarlı, varsayılan olarak aksan katlamalı (`israr` → `ısrar`) metin ve `#etiket` araması.
- **Arşiv görünümü** ve **Not Detay** (alıntı, yorum, kaynak, sayfa, etiket, tekrar durumu, Sabitle/Arşivle, bağlı görevler).

### Sekme 3: Alarmlar & Ayarlar
- Yaklaşan hatırlatıcılar ve alışkanlık saatleri.
- **Bildirim durumu kartı:** İzin kapalıysa kalıcı uyarı + "Ayarları Aç" düğmesi.
- Tekrar tercihleri: özet bildirim saati, günlük kart limiti, gün başlangıç saati (`00:00` varsayılan, Gece Kuşu `04:00`).
- Android 14+ için tam dakika izni (`SCHEDULE_EXACT_ALARM`) yönlendirmesi; Xiaomi/Samsung pil optimizasyonu rehberi.
- Tema, hesap, senkronizasyon durumu, JSON/Markdown dışa aktarma.
- **Gizlilik:** analytics/crash rızası aç/kapa, KVKK Aydınlatma Metni, kalıcı hesap silme.

### Ortak Hızlı Yakala (`+`)
Modlar: `Yaz` | `Kamera OCR` | `Sesli Dikte` | `Hızlı Görev`. Son kaynak ön seçili; sayfa no ve etiket çiplerle seçilir.

---

## 6. Çekirdek Motorlar

### 6.1. Mantıksal Gün ve Tarih Anahtarları

Tüm "gün" hesapları tek bir yardımcıdan geçer ve **yalnızca takvim aritmetiği** kullanır (`Duration` ile saat çıkarma yok; yaz saati gecelerinde kayma olmaz):

```dart
DateTime logicalDate(DateTime nowLocal, int dayStartHour) {
  final base = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  return nowLocal.hour < dayStartHour
      ? DateTime(base.year, base.month, base.day - 1)
      : base;
}

String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String addDays(String key, int n) {
  final d = DateTime.parse(key);
  return dateKey(DateTime(d.year, d.month, d.day + n));
}
```

- **`todayKey`** = `dateKey(logicalDate(DateTime.now(), dayStartHour))`.
- **Tekrar zamanı bir saat değil bir gündür:** `Note.nextReviewDateKey` (`YYYY-MM-DD`) saklanır. Kartı 22:00'de işaretleyen kullanıcının "+3 gün" kartı, üçüncü günün mantıksal başlangıcından itibaren zamanı gelmiş sayılır.
- "Bugün zamanı gelmiş" koşulu: `nextReviewDateKey <= todayKey` (ISO tarih dizeleri sözlük sırasıyla doğru karşılaştırılır).
- Saat dilimi değişiminde geçmiş anahtarlar değişmez; yeni anahtarlar yeni yerel saate göre üretilir.

### 6.2. Aralıklı Tekrar Motoru (Sadeleştirilmiş Leitner)

**Normal notlar:**
- **Hatırladım:** `min(basamak + 1, 6)`
- **Tekrar Göster:** `max(basamak - 2, 1)`
- Yeni basamağın bekleme süresi `N` ise: `nextReviewDateKey = addDays(todayKey, N)`.

| Basamak | Bekleme | "Hatırladım" | "Tekrar Göster" |
| :--- | :--- | :--- | :--- |
| **1** | 1 gün | B2 (+3 gün) | B1 (+1 gün) |
| **2** | 3 gün | B3 (+7 gün) | B1 (+1 gün) |
| **3** | 7 gün | B4 (+14 gün) | B1 (+1 gün) |
| **4** | 14 gün | B5 (+30 gün) | B2 (+3 gün) |
| **5** | 30 gün | B6 (+60 gün) | B3 (+7 gün) |
| **6** | 60 gün | B6 (+60 gün) | B4 (+14 gün) |

**Sabitlenen notlar (tavan Basamak 3):**
- **Hatırladım:** `min(basamak + 1, 3)` → sabitli bir not en fazla 7 günde bir gelir.
- **Tekrar Göster:** normal kuralla aynı, `max(basamak - 2, 1)`.
- **Sonradan sabitleme:** Basamak > 3 olan bir not sabitlenirse `boxLevel = 3`, `nextReviewDateKey = min(mevcut, addDays(todayKey, 7))`.
- **Sabitlemeyi kaldırma:** Basamak ve tarih olduğu gibi kalır; sonraki "Hatırladım" ile normal ilerleme devam eder.

**Ortak kurallar:**
- **Yeni not:** Basamak 1, `nextReviewDateKey = addDays(todayKey, 1)`.
- **Çift yönlü kota** (`dailyLimit = 5`, `pinCap = 2`): (1) Zamanı gelen sabitlenenlerden `min(n, 2)` alınır; (2) kalan slotlar normal kuyruktan dolar; (3) normal kuyruk yetmezse kalan slotlar artan sabitlenenlerle dolar.
- **Backlog:** En eski `nextReviewDateKey`'den başlayarak sunulur. Taşan kartların basamağı düşmez, ertesi güne devreder.
- **Tekrar güncellemeleri `updatedAt`'i değiştirmez** (bkz. 7.4). Yalnızca `boxLevel`, `nextReviewDateKey`, `lastReviewedAt` alan bazlı `update` ile yazılır.

### 6.3. Bildirim İzinleri

Faz 3b'nin tamamı izne bağlı olduğu için izin akışı açıkça tanımlıdır.

- **Ne zaman istenir:** İlk not kaydedildikten hemen sonra, bağlamlı bir alt sayfa ile: *"Bu notu yarın sana hatırlatayım mı?"* → **Evet** sistem izin penceresini açar (Android 13+ `POST_NOTIFICATIONS`, iOS `requestPermissions(alert, sound, badge)`). **Şimdi değil** pencereyi açmaz. Kullanıcı ilk not yerine önce hatırlatıcılı bir görev oluşturursa aynı akış orada tetiklenir.
- **Neden ilk açılışta değil:** Kullanıcı değeri görmeden izin istemek red oranını artırır, Android'de iki redden sonra sistem penceresi bir daha gösterilmez.
- **Reddedilirse:**
  - Bugün ekranında bir kez, kapatılabilir bilgi şeridi: *"Bildirimler kapalı, tekrar zamanı gelen notlarını hatırlatamıyorum."*
  - Ayarlar'da kalıcı durum kartı ve **"Ayarları Aç"** düğmesi (uygulamanın sistem bildirim ayarlarına derin bağlantı). Android'de sistem penceresi artık açılamıyorsa doğrudan bu yol kullanılır.
  - "Şimdi değil" diyen kullanıcıya bağlamlı istek en fazla bir kez daha (ör. ilk hatırlatıcılı görevde) gösterilir.
- **Planlayıcı davranışı:** `NotificationPlanner` her çalışmada önce izin durumunu kontrol eder. İzin yoksa hiçbir şey zamanlamaz ve durumu yerelde `notificationsGranted = false` olarak tutar. Uygulama ön plana döndüğünde izin yeniden kontrol edilir; izin verildiyse planlayıcı tam plan üretir.
- `SCHEDULE_EXACT_ALARM` bundan ayrı, isteğe bağlı bir izindir (bkz. 6.4).

### 6.4. Bildirim Planlayıcısı (Faz 3b)

Tüm zamanlama tek bir `NotificationPlanner` servisinden geçer. Planlayıcı **idempotenttir**: uygulama açılışında, ön plana dönüşte, kart incelemesinde, görev değişikliğinde ve cihaz açılışında (`BOOT_COMPLETED`) aynı girdiyle aynı planı üretir.

**a) Günlük özet bildirimi: 7 gün önden zamanlama**
- Önümüzdeki 7 mantıksal günün her biri için `dailyReviewTime` saatinde birer bildirim sabit kimliklerle (`summary_0` … `summary_6`) zamanlanır.
- Her yeniden planlamada gün `d` için: **o gün zamanı gelmiş ve incelenmemiş kart varsa zamanla, yoksa iptal et.** Yerel önbellekten hesaplanır.
- Backlog varken kartlar her gün zamanı gelmiş kalır, bildirim her gün tetiklenir.
- Metin sayı içermez: *"Bugün tekrar zamanı gelen Dipnot notların seni bekliyor."* 7. gün: *"Bir süredir uğramadın, notların seni bekliyor."*

**b) Alışkanlık hatırlatıcıları: tekrarlayan tetikleyici**
- `daily`: **1 slot**, `matchDateTimeComponents: time`.
- `weekly`: seçilen her gün için **1 slot**, `matchDateTimeComponents: dayOfWeekAndTime`.
- Bugün tamamlanan alışkanlığın bildirimi iptal edilip ilk tetiklenmesi yarından başlayacak şekilde yeniden zamanlanır.

**c) Tek seferlik görev hatırlatıcıları: kayan pencere**
- Yalnızca `reminderAt` dolu ve tamamlanmamış görevler, en yakından başlayarak pencereye alınır.

**iOS 64 slot bütçesi:**

| Kalem | Slot |
| :--- | :--- |
| Yedek | 4 |
| Günlük özet | 7 |
| Alışkanlıklar | daily başına 1, weekly başına seçilen gün sayısı |
| Tek seferlik görevler | `64 − 4 − 7 − alışkanlık slotları` (en yakınlar) |

Alışkanlık slotları 40'ı aşarsa Ayarlar'da uyarı gösterilir.

**Android:**
- Varsayılan `AndroidScheduleMode.inexactAllowWhileIdle` (ek izin gerektirmez, birkaç dakika sapabilir). Kullanıcı Ayarlar'dan `SCHEDULE_EXACT_ALARM` verirse `exactAllowWhileIdle`.
- `RECEIVE_BOOT_COMPLETED` ile cihaz açılışında planlayıcı yeniden çalışır.

### 6.5. Çoklu Yakalama (Faz 4)
- **OCR:** Google ML Kit, cihaz içi. Çek → kırp → tanınan metni düzenle → kaydet.
- **Sesli dikte:** `speech_to_text`, `tr_TR` öncelikli.

### 6.6. Tam Ekran Alarm (V1.1)

| | V1 | V1.1 |
| :--- | :--- | :--- |
| **Android** | Yerel bildirim | `Full-Screen Intent` alarm ekranı, Ertele/Kapat, bağlı alıntı görünür; Android 14+ manuel izin akışı |
| **iOS** | Yerel bildirim | `Time-Sensitive` + en fazla 30 sn özel ses |

---

## 7. Veri Modeli ve Senkronizasyon

```mermaid
erDiagram
    UserSettings ||--o{ Source : "owns"
    UserSettings ||--o{ Note : "owns"
    UserSettings ||--o{ Task : "owns"
    Source ||--o{ Note : "groups"
    Note ||--o{ Task : "spawns"
    Task ||--o{ TaskCompletion : "logs"

    UserSettings {
        string uid PK
        string dailyReviewTime
        int dailyCardLimit
        int dayStartHour
        string themeMode
        string lastUsedSourceId
        bool analyticsConsent
        timestamp updatedAt
    }

    Source {
        string id PK
        string title
        string author
        string type
        bool isSystem
        int colorIndex
        string pendingDelete
        bool isDeleted
        timestamp deletedAt
        timestamp createdAt
        timestamp updatedAt
    }

    Note {
        string id PK
        string sourceId FK
        string content
        string reflection
        string pageNumber
        list tags
        string captureMethod
        int boxLevel
        bool isPinned
        bool isArchived
        bool isDeleted
        string nextReviewDateKey
        timestamp lastReviewedAt
        timestamp deletedAt
        timestamp createdAt
        timestamp updatedAt
    }

    Task {
        string id PK
        string linkedNoteId FK
        string linkedNotePreview
        string title
        string repeatType
        list repeatDays
        string reminderTime
        string dueDateKey
        timestamp reminderAt
        string alertLevel
        bool isCompleted
        string completedDateKey
        string lastCompletedDate
        string previousCompletedDate
        int currentStreak
        bool isArchived
        bool isDeleted
        timestamp deletedAt
        timestamp createdAt
        timestamp updatedAt
    }

    TaskCompletion {
        string dateKey PK
        timestamp completedAt
    }
```

**Koleksiyon yolları:** `users/{uid}/sources`, `users/{uid}/notes`, `users/{uid}/tasks`, `users/{uid}/tasks/{taskId}/completions/{yyyy-MM-dd}`, `users/{uid}/settings/preferences`. Firestore konumu `eur3` (çok bölgeli AB) veya `europe-west3`.

**Zaman damgaları:** `createdAt`, `updatedAt`, `deletedAt` her zaman `FieldValue.serverTimestamp()` ile yazılır, istemci saati kullanılmaz (bkz. 7.4). `completedAt` ve `lastReviewedAt` yalnızca bilgi amaçlıdır, sıralama ve senkronizasyonda kullanılmaz.

### 7.1. Sistem Kaynağı ve Security Rules
- İlk girişte `sources/general` (`isSystem: true`, başlık *Genel Alıntılar*) `set(..., merge: true)` ile idempotent biçimde oluşturulur.
- **Security Rules (yalnızca arayüz değil, sunucu da zorlar):**
  - Tüm yollar: `request.auth.uid == userId`.
  - `sources/general`: oluşturmada `isSystem == true` zorunlu; güncellemede `isSystem`, `isDeleted`, `pendingDelete` alanları değiştirilemez; silme yasak.
  - Diğer kaynaklar: `isSystem` yalnızca `false` olabilir (kullanıcı kendi kaynağını sistem kaynağı yapamaz).
  - `updatedAt` ve `createdAt` yazımlarında `request.time` eşitliği zorunlu (yani yalnızca `serverTimestamp()` kabul edilir).
- Kurallar Faz 1'de emülatör testleriyle birlikte yazılır.

### 7.2. Sorgular ve İndeksler

| Ekran | Sorgu | Bileşik İndeks |
| :--- | :--- | :--- |
| Bugün: sabitlenen kartlar | `isArchived == false`, `isPinned == true`, `nextReviewDateKey <= todayKey`, `orderBy(nextReviewDateKey)`, `limit(dailyLimit)` | `(isArchived, isPinned, nextReviewDateKey)` |
| Bugün: normal kartlar | Aynısı, `isPinned == false` | Aynı indeks |
| Bugün: alışkanlıklar | `isArchived == false`, `repeatType in ['daily', 'weekly']` | `(isArchived, repeatType)` |
| Bugün: açık görevler | `isArchived == false`, `repeatType == 'none'`, `isCompleted == false` | `(isArchived, repeatType, isCompleted)` |
| Bugün: bugün tamamlananlar | `isDeleted == false`, `repeatType == 'none'`, `completedDateKey == todayKey` | `(isDeleted, repeatType, completedDateKey)` |
| Kütüphane: kaynaklar | `isDeleted == false` (istemcide `pendingDelete == null` süzülür) | Tek alan |
| Kütüphane: kaynağın notları | `sourceId == id`, `isDeleted == false`, `orderBy(createdAt, desc)`, `limit(30)` + imleç | `(sourceId, isDeleted, createdAt)` |
| Kütüphane: Arşiv | `isArchived == true`, `isDeleted == false`, `orderBy(updatedAt, desc)`, `limit(30)` + imleç | `(isArchived, isDeleted, updatedAt)` |
| Senkronizasyon: delta | `orderBy(updatedAt)`, `orderBy(__name__)`, `startAfter(cursorTs, cursorId)`, `limit(200)` | Tek alan (otomatik) |

### 7.3. Tekrar Kuralı ve Seri (Streak)

| `repeatType` | `repeatDays` | Bugün listesine düşme koşulu |
| :--- | :--- | :--- |
| `none` | `[]` | `isCompleted == false` ve (`dueDateKey` boş veya `<= todayKey`); ya da `completedDateKey == todayKey` |
| `daily` | `[]` | Her gün |
| `weekly` | ISO hafta günleri, ör. `[1, 3, 5]` | `todayKey`'in hafta günü `repeatDays` içindeyse |

- `reminderTime` (`HH:mm`) alışkanlık bildirim saati; `reminderAt` tek seferlik görevin hatırlatma zamanı.
- "Bugün tamam": `lastCompletedDate == todayKey`.
- `isDueToday(task, todayKey)` ve `previousScheduledDay(task, dateKey)` saf fonksiyonlardır, birim testlerinin kaynağı bu tablodur.

**Seri tanımı:**
- Seri, **planlanmış günlerin** arka arkaya tamamlanma sayısıdır. Planlanmamış günler (ör. `[1, 3, 5]` alışkanlığı için Salı) seriyi **bozmaz**. `daily` için her gün planlıdır.
- Bugün henüz tamamlanmamışsa seri gün bitene kadar bozulmuş sayılmaz.
- **Saklama:** Seri `Task.currentStreak` alanında tutulur, completions koleksiyonu her seferinde okunmaz.
  - **Tamamla:** `lastCompletedDate == previousScheduledDay(task, todayKey)` ise `currentStreak + 1`, değilse `1`.
  - **Geri al:** `currentStreak - 1` (en az 0). Tamamlama seriyi ya bir artırmış ya da 1'den başlatmıştır; iki durumda da bu doğru önceki değeri verir.
  - **Gösterim (yazma yok):** `lastCompletedDate` bugün ya da `previousScheduledDay(task, todayKey)` ise `currentStreak` gösterilir, değilse `0`.
- Geçmiş takvim görünümü yalnızca son 60 günün completions belgelerini okur (`documentId` aralık sorgusu).

### 7.4. Senkronizasyon ve Yerel Arama İndeksi

**Neden sunucu zaman damgası:** İstemci saatiyle yazılan `updatedAt`, delta senkronizasyonda belge kaçırır (B cihazı çevrimdışıyken T1'de yazar, A'nın imleci T2 > T1'e ilerledikten sonra B senkronize olursa A bu belgeyi hiç görmez). `serverTimestamp()` çevrimdışı yazımlarda değeri **sunucuya ulaştığı an** atar; bu yüzden geç gelen yazım her zaman A'nın imlecinden sonra sıralanır.

**Akış:**
- **Kendi yazımların:** Yerel indekse yazma anında doğrudan işlenir (sunucu damgasını beklemez).
- **Diğer cihazların değişiklikleri:** Delta sorgusu `orderBy(updatedAt), orderBy(__name__)` ile `(cursorTs, cursorId)` imlecinden sonrasını sayfalar. İmleç çifti, aynı damgalı belgelerin atlanmasını önler. İmleç yalnızca **sunucu onaylı** belgelerden ilerletilir (`hasPendingWrites == false`).
- **Uygulama açıkken:** Aynı delta sorgusu bir snapshot listener olarak dinlenir. Kalıcı önbellek sayesinde bağlantı kopup geri geldiğinde değişiklikler kendiliğinden gelir.
- **Neden tüm koleksiyonu dinlemiyoruz:** Bağlantı uzun süre koptuktan sonra yeniden bağlanan bir listener, tüm sonuç kümesini yeniden okur ve ücretlendirilir. Büyük bir kütüphanede bu her açılışta binlerce okuma demek. Delta sorgusu yalnızca değişenleri getirir.

**Tombstone ve eşikler:**
- Silmeler fiziksel değil, tombstone'dur (bkz. 7.6). Delta sorgusu silmeleri de getirir, yerel indeks kaydı kaldırır.
- 30 günden eski tombstone'lar istemci tarafından fiziksel olarak silinir.
- Son senkronizasyonu **25 günden** eski olan cihaz delta yerine **tam yeniden indeksleme** yapar. 5 günlük pay, tombstone fiziksel olarak silinmeden önce her cihazın onu görmesini garanti eder.

**`updatedAt` kuralı:** Yalnızca içerik değişiminde güncellenir (`content`, `reflection`, `tags`, `sourceId`, `pageNumber`, `title`, `isArchived`, `isPinned`, silme). "Hatırladım / Tekrar Göster" ve alışkanlık tamamlama `updatedAt`'e dokunmaz; yeniden indeksleme tetiklemez.

**Normalizasyon (indekste ve sorguda, varsayılan):**
1. Türkçe küçültme: `İ → i`, `I → ı`, sonra `toLowerCase()`.
2. Aksan katlama (varsayılan açık): `ı → i`, `ş → s`, `ğ → g`, `ü → u`, `ö → o`, `ç → c`.
- `israr`, `ISRAR`, `Israr` aramaları `ısrar` içeren notu bulur. Görüntülenen metin değişmez.
- Başlangıçta bellek içi indeks; 2.000+ notta aynı `NoteSearchIndex` arayüzü arkasında `drift` + FTS5.

### 7.5. Alışkanlık Tamamlama ve Çevrimdışı Güvenli Undo

`WriteBatch` okuma yapamaz, transaction'lar çevrimdışı çalışmaz; bu yüzden undo okuma gerektirmez.

- **Kural:** Yalnızca **bugünün** tamamlaması işaretlenip geri alınabilir. Geriye dönük işaretleme V2'de.
- **Tamamla** (tek `WriteBatch`, istemcideki `Task` belgesinden; yalnızca `lastCompletedDate != todayKey` ise):
  - `completions/{todayKey}` oluştur.
  - `previousCompletedDate = lastCompletedDate`, `lastCompletedDate = todayKey`, `currentStreak` 7.3'e göre.
- **Geri al** (tek `WriteBatch`):
  - `completions/{todayKey}` sil.
  - `lastCompletedDate = previousCompletedDate`, `previousCompletedDate = null`, `currentStreak = max(currentStreak - 1, 0)`.
- Tek seferlik görevlerde: tamamla → `isCompleted = true`, `completedDateKey = todayKey`; geri al → `isCompleted = false`, `completedDateKey = null`.

### 7.6. Silme, Tombstone ve Arşivleme

**Tombstone kuralı (Note, Task ve Source için aynı):**
- `isDeleted = true`, `isArchived = true` (Source'ta `isArchived` yoktur, yalnızca `isDeleted`), `deletedAt = serverTimestamp()`, `updatedAt = serverTimestamp()`.
- **İçerik boşaltılır:** Silinen kullanıcı verisi 30 gün boyunca Firestore'da durmaz.

| Varlık | Boşaltılan alanlar | Kalan alanlar |
| :--- | :--- | :--- |
| Note | `content`, `reflection`, `pageNumber`, `tags` | kimlik, `sourceId`, bayraklar, zaman damgaları |
| Task | `title`, `linkedNotePreview`, `reminderTime`, `reminderAt` | kimlik, bayraklar, zaman damgaları |
| Source | `title`, `author` | kimlik, bayraklar, zaman damgaları |

- Silinen görevin completions alt belgeleri tombstone sırasında aynı akışla silinir (450'lik parçalar).
- Not silindiğinde bağlı görevler silinmez: `linkedNoteId = null`, `linkedNotePreview` korunur (kullanıcıya görevin parçası olarak gösterilen, bilinçli bir kopya). Bu davranış aydınlatma metninde belirtilir.

**Kaynak silme (devam ettirilebilir):**
1. Kullanıcı modu seçer. Kaynağa `pendingDelete: 'move' | 'cascade'` ve `updatedAt` yazılır. Kaynak arayüzden hemen gizlenir.
2. Kaynağa ait, silinmemiş notlar en fazla 450'lik parçalar halinde işlenir:
   - `move`: `sourceId = 'general'`, `updatedAt` güncellenir.
   - `cascade`: her not 7.6 tombstone kuralıyla silinir.
3. Not kalmayınca kaynağa tombstone yazılır ve `pendingDelete = null`.
4. **Kesinti olursa:** Her açılışta `pendingDelete != null` olan kaynaklar, kayıtlı modla adım 2'den devam ettirilir. Mod Firestore'da durduğu için başka cihazda da devam edebilir; işlem idempotenttir.

**Arşivleme:** `isArchived = true`, `isDeleted = false`. Tekrar kuyruğundan ve Bugün'den çıkar, Kütüphane > Arşiv'de kalır, aranabilir.

### 7.7. Çakışma Çözümü
- Not içeriği ve etiketlerde Firestore'un varsayılan **son yazan kazanır** davranışı bilinçli olarak kabul edilir.
- Tekrar alanları alan bazlı `update` ile yazılır; içerik düzenlemesi tekrar ilerlemesini ezmez. İki cihaz aynı karta çevrimdışı "Hatırladım" derse seviye +1 artar.
- `completions/{dateKey}` anahtarlı olduğu için tamamlamalar idempotenttir.
- Bildirimler cihaz yereldir; başka cihazdan eklenen görev, hedef cihazda planlayıcı çalışana kadar bildirim kurmaz. Ayarlar'da belirtilir; FCM ile eşitleme V2'de.

---

## 8. Hesap, Kimlik ve Gizlilik

### 8.1. Giriş Yöntemleri
- Android: Google + E-posta.
- iOS: Google + E-posta + **Sign in with Apple** (App Store Yönergesi 4.8).

### 8.2. Kalıcı Hesap Silme

**Uygulama içi akış (sıra önemlidir):**
1. Ayarlar > Hesabı Sil → onay metni.
2. **Yeniden kimlik doğrulama** (Google / Apple / şifre).
3. **Apple kullanıcısıysa token iptali:** Yeniden doğrulamada Apple'dan taze `authorizationCode` alınır ve Apple'ın REST `/auth/revoke` uç noktası çağrılarak token iptal edilir (App Store bunu bekler). Uygulama yolu: FlutterFire `FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code)`. Bu istemci yolu yetersiz kalırsa aynı adım `deleteAccount` fonksiyonuna taşınır: fonksiyon kodu Apple `/auth/token` ile refresh token'a çevirir ve `/auth/revoke` çağırır (Apple özel anahtarı Secret Manager'da).
4. İstemci **callable Cloud Function** `deleteAccount`'u çağırır: Admin SDK ile `firestore.recursiveDelete(users/{uid})` (tüm alt koleksiyonlar dahil), ardından `auth.deleteUser(uid)`.
5. **Yerel temizlik:** tüm bildirimleri iptal et → yerel arama indeksini sil → `FirebaseFirestore.instance.terminate()` → `clearPersistence()` → çıkış yap → giriş ekranına dön. (`clearPersistence()` yalnızca `terminate()` sonrasında çalışır; ardından Firestore örneği yeniden başlatılır.)

**Web üzerinden silme talebi (Google Play zorunluluğu):** Hesap oluşturulan uygulamalar için Play, uygulama içi silmeye ek olarak uygulamayı yüklemeden erişilebilen bir silme talebi sayfası ister. Firebase Hosting'de basit bir sayfa (silinen veri türleri, süre, talep e-postası/formu) yayınlanır ve linki Play Console'daki Veri Güvenliği bölümüne eklenir.

> [!WARNING]
> Cloud Functions **Blaze planı** gerektirir. Bu ölçekte ücretsiz kota içinde kalır, ancak Google Cloud'da bütçe uyarısı (ör. 5 USD) kurulmalıdır.

### 8.3. Analitik, Crash Raporlama ve KVKK
- `firebase_analytics` ve `firebase_crashlytics` **varsayılan kapalı** başlar (manifest ve `Info.plist`'te otomatik toplama kapalı). Kayıt ekranında KVKK aydınlatma metninden **ayrı** bir açık rıza onay kutusuyla açılır, Ayarlar'dan geri alınabilir.
- Play **Veri Güvenliği** formu ve App Store **Gizlilik Etiketleri** doldurulur.
- **Aydınlatma metni** şunları içerir: hangi verinin nerede tutulduğu (`eur3`), silinen notların içeriğinin silme anında boşaltıldığı ve kalan teknik kaydın 30 gün içinde tamamen kaldırıldığı, nottan türeyen görevlerde alıntı özetinin görevin parçası olarak saklandığı, hesap silmenin tüm verileri kalıcı olarak kaldırdığı.
- KVKK'nın 2024'te değişen yurt dışı aktarım hükümleri nedeniyle metin ve aktarım dayanağı **yayından önce bir hukukçuya gösterilir**.
- Not içerikleri, kitap adları ve yorumlar hiçbir analitik olayına eklenmez.

---

## 9. Görsel Tasarım Sistemi

| Token | Açık Mod | Koyu Mod | Kullanım |
| :--- | :--- | :--- | :--- |
| **Arka Plan** | `#FAF7F2` | `#161513` | Sayfa zemini |
| **Kart Yüzeyi** | `#FFFFFF` | `#211F1C` | Alıntı ve görev kartları |
| **İkincil Yüzey** | `#F2ECE1` | `#2C2925` | Çipler, giriş alanları |
| **Ana Metin** | `#1F1D1A` | `#F2EDE4` | Alıntılar, başlıklar |
| **İkincil Metin** | `#6B655D` | `#A69F95` | Yazar, sayfa, tarih |
| **Vurgu (`Accent`)** | `#9E4728` | `#D98A54` | `+`, aktif sekme, rozet |
| **Vurgu Üzeri Metin** | `#FFFFFF` (~6.2:1) | `#161513` (~6.6:1) | Vurgu içindeki metin/ikon |
| **Başarı** | `#2E6B49` | `#5FA87D` | Tamamlanan, "Hatırladım" |

- **Tipografi:** Alıntılar `Newsreader` / `Lora`; arayüz `Plus Jakarta Sans` / `Inter`.

---

## 10. Teknoloji Yığını

| Katman | Paket | Görev |
| :--- | :--- | :--- |
| Durum & Mimari | `flutter_riverpod`, katmanlı mimari | Reaktif, test edilebilir durum |
| Navigasyon | `go_router` | 3 sekmeli shell, bildirimden derin bağlantı |
| Kimlik & Veri | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `sign_in_with_apple` | Giriş, offline-first senkronizasyon |
| Sunucu | Cloud Functions (`deleteAccount`), Firebase Hosting (silme talebi sayfası) | Hesap silme, Play zorunluluğu |
| Yerel Arama | `NoteSearchIndex` (bellek içi → `drift` + FTS5) | Türkçe, aksan katlamalı arama |
| Analitik | `firebase_analytics`, `firebase_crashlytics` (opt-in) | Anonim metrikler, çökme takibi |
| OCR | `google_mlkit_text_recognition`, `image_picker`, `image_cropper` | Cihaz içi sayfa tarama |
| Dikte | `speech_to_text` | `tr_TR` konuşmadan metne |
| Bildirim | `flutter_local_notifications`, `timezone`, `flutter_timezone`, `permission_handler` | İzin, planlayıcı, tekrarlayan tetikleyiciler |
| Alarm (V1.1) | `alarm` | Tam ekran Android alarmı |
| Tema | `google_fonts`, `flutter_localizations`, `intl` | Tipografi, Türkçe tarih biçimleri |
| Test | `flutter_test`, Firebase Emulator Suite, `fake_cloud_firestore` | Saf fonksiyonlar, Security Rules, repository testleri |

---

## 11. Yol Haritası, Riskler ve Metrikler

### 11.1. Fazlar

1. **Faz 1 — İskelet & Veri Katmanı:** Proje, tema, Firebase Auth + Firestore (`eur3`), Security Rules + emülatör testleri, indeksler, tarih yardımcıları (`logicalDate`, `addDays`), `sources/general`, Kaynak/Not CRUD (sunucu zaman damgası, içerik boşaltan tombstone, `pendingDelete` akışı), delta senkronizasyon + `NoteSearchIndex` + normalizasyon, 3 sekmeli navigasyon, Hızlı Ekle (metin).
2. **Faz 2 — Leitner & Bugün Kartları:** Tekrar motoru (sabitli tavan dahil), çift sorgulu kota, backlog, Bugün kart akışı, Arşiv görünümü.
3. **Faz 3a — Görev & Alışkanlık:** Nottan görev/alışkanlık türetme, `repeatType`/`repeatDays`, `isDueToday`, completions, undo, `currentStreak`, sınırlı görev sorguları.
4. **Faz 3b — Bildirimler (V1 MVP tamam):** Bağlamlı izin akışı ve red durumları, `NotificationPlanner`, 7 günlük özet, tekrarlayan alışkanlık tetikleyicileri, iOS slot bütçesi, `BOOT_COMPLETED`, exact alarm izin akışı, pil optimizasyonu rehberi.
5. **Faz 4 — Çoklu Yakalama:** Kamera OCR ve sesli dikte.
6. **Faz 5 — Mağazaya Çıkış:** Sign in with Apple + token iptali, `deleteAccount` Cloud Function + Blaze + bütçe uyarısı, web silme talebi sayfası, analytics opt-in ekranı, KVKK metni (hukukçu onaylı), Veri Güvenliği / Gizlilik Etiketleri, dışa aktarma, erişilebilirlik denetimi, mağaza görselleri.
7. **V1.1:** Tam ekran Android alarmı ve iOS `Time-Sensitive`.
8. **V2:** Ana ekran widget'ı, opsiyonel AI önerileri, FCM ile cihazlar arası bildirim eşitleme, geriye dönük alışkanlık işaretleme.

### 11.2. Teknik Riskler

> [!IMPORTANT]
> - **Bildirimler (Faz 3b):** İzin reddi tüm hatırlatma değerini sıfırlar; bağlamlı istek ve Ayarlar kurtarma yolu bu yüzden zorunlu. Android 14+'ta `SCHEDULE_EXACT_ALARM` varsayılan kapalı, `BOOT_COMPLETED` olmadan yeniden başlatmada bildirimler kaybolur, Xiaomi/Samsung arka plan kısıtları rehber gerektirir. iOS'ta 64 bekleyen bildirim sınırı slot bütçesiyle yönetilir.
> - **Senkronizasyon doğruluğu (Faz 1):** Delta senkronizasyon yalnızca sunucu zaman damgası ve `(updatedAt, docId)` imleciyle güvenilirdir; emülatörde iki istemcili çevrimdışı senaryo testleri yazılmalıdır.
> - **Mağaza ve hukuk (Faz 5):** Hesap silme Blaze planı, Apple token iptali ve Play web silme sayfası gerektirir. KVKK metni hukuki onaydan geçmelidir.
> - **Tam ekran alarm (V1.1):** Android 14+'ta `USE_FULL_SCREEN_INTENT` Play'de varsayılan olarak yalnızca alarm/arama uygulamalarına verilir.

### 11.3. Başarı Metrikleri

> [!NOTE]
> Analytics açık rızaya bağlı olduğu için metrikler yalnızca rıza veren kullanıcıları ölçer; örneklem küçük ve yanlı olacaktır. Aşağıdaki değerler **kesin hedef değil, yön göstergesidir.** Başlangıçta en güvenilir veri kendi kullanımın ve birkaç arkadaşınki olacak; bunu kısa haftalık notlar ve görüşmelerle destekle.

| Metrik | Tanım | Yön göstergesi |
| :--- | :--- | :--- |
| **D7 Retention** | Kurulumdan 7 gün sonra uygulamayı açanlar | İlk ölçüm baz alınır; %20–25 civarı iyi işaret |
| **Haftalık incelenen kart** | Aktif kullanıcı başına haftalık işlenen kart | ≥ 15 |
| **Nottan aksiyona dönüşüm** | Göreve/alışkanlığa çevrilen not oranı | ≥ %15 |
| **Yakalama süresi (mod bazlı)** | `+`'ya basıştan kayda kadar | Metin < 15 sn · Dikte < 20 sn · OCR < 30 sn |
| **Bildirim etkileşimi** | Özet bildirimine dokunup en az 1 kart inceleme | ≥ %35 |
| **Bildirim izni oranı** | Bağlamlı istekte izin verenler | İzlenir (izin akışının etkinliği) |

**Analitik olayları** (yalnızca rıza verilmişse, içerik yok):

| Olay | Parametreler |
| :--- | :--- |
| `note_captured` | `mode` (`text` / `ocr` / `voice`), `duration_ms` |
| `card_reviewed` | `result` (`remembered` / `again`), `box_level`, `is_pinned` |
| `note_to_task_converted` | `repeat_type` |
| `daily_reminder_opened` | `day_offset` (0–6) |
| `notification_permission_result` | `granted` (bool), `surface` (`first_note` / `first_task` / `settings`) |

---

## 12. Sürüm Notları (v1.3 → v1.4)

| Konu | Değişiklik |
| :--- | :--- |
| Delta senkronizasyon | `updatedAt` ve diğer damgalar `serverTimestamp()`; imleç `(updatedAt, docId)`; imleç yalnızca sunucu onaylı belgelerle ilerler; açıkken aynı delta sorgusu listener olarak dinlenir |
| Eşikler | Tombstone temizliği 30 gün, tam yeniden indeksleme eşiği 25 gün |
| Kaynak silme | `pendingDelete: 'move' \| 'cascade'` önce yazılır, tombstone en son; açılışta devam ettirme |
| Tombstone | Note, Task ve Source için aynı kural; silinen görev artık Bugün'e dönmüyor; içerik alanları boşaltılıyor; silinen görevin completions'ı da siliniyor |
| İndeksler | Arşiv görünümü `(isArchived, isDeleted, updatedAt)` ve delta sorgusu eklendi |
| Sabitli notlar | Hatırladım `min(basamak + 1, 3)`; sonradan sabitlemede basamak 3'e iner, tarih `min(mevcut, bugün + 7)` |
| Bildirim izni | İlk nottan sonra bağlamlı istek, red durumunda şerit + Ayarlar kartı, izin yoksa planlayıcı zamanlama yapmaz |
| Hesap silme | Apple token iptali, `terminate()` → `clearPersistence()` sırası, Play web silme sayfası |
| Tarih yardımcısı | `logicalDate` yalnızca takvim aritmetiğiyle |
| Seri | Planlanmamış günler seriyi bozmaz; `Task.currentStreak` ile okumasız hesap; geçmiş görünümü son 60 gün |
| Security Rules | `general` kaynağının `isSystem`, `isDeleted`, `pendingDelete` alanları ve silinmesi sunucu tarafında kilitli; damgalarda `request.time` zorunlu |
| Metrikler | Yön göstergesi olarak yeniden çerçevelendi; izin oranı ve `notification_permission_result` olayı eklendi |
| Fazlar | Tam ekran alarm V1.1'e taşındı; Faz 5 yalnızca mağazaya çıkış |
