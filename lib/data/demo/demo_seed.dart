import '../../core/utils/logical_date.dart';
import '../../domain/models/source.dart';
import '../../domain/models/task.dart';
import '../in_memory/in_memory_store.dart';

/// Populates a realistic Turkish sample library and habits for quick testing.
class DemoSeed {
  const DemoSeed._();

  static void seed(InMemoryStore store) {
    final todayKey = logicalDateKey(
      store.now(),
      store.settings.dayStartHour,
    );

    final atomic = store.createSource(
      title: 'Atomik Alışkanlıklar',
      author: 'James Clear',
      type: SourceType.book,
      colorIndex: 0,
    );
    final deepWork = store.createSource(
      title: 'Derin Çalışma',
      author: 'Cal Newport',
      type: SourceType.book,
      colorIndex: 2,
    );
    final meditations = store.createSource(
      title: 'Kendime Düşünceler',
      author: 'Marcus Aurelius',
      type: SourceType.book,
      colorIndex: 1,
    );

    final note1 = store.createNote(
      sourceId: atomic.id,
      content:
          'Yeni bir alışkanlık başlatırken harcanan süre iki dakikayı geçmemelidir; asıl mesele önce standartı değil, ritüeli oturtmaktır.',
      reflection:
          'Her akşam sadece kitabı elime alıp 1 sayfa açsam bile devamı geliyor.',
      pageNumber: '162',
      tags: const ['alışkanlık', '2dakikakuralı', 'süreklilik'],
      todayKey: todayKey,
      dueImmediately: true,
    );

    final note2 = store.createNote(
      sourceId: atomic.id,
      content:
          'Hedeflerinin seviyesine yükselmezsin; sistemlerinin seviyesine düşersin.',
      reflection: 'Ortam tasarımını telefonsuz bir okuma köşesine göre kur.',
      pageNumber: '27',
      tags: const ['sistem', 'odak'],
      todayKey: todayKey,
      dueImmediately: true,
    );

    final note3 = store.createNote(
      sourceId: deepWork.id,
      content:
          'Zihnini dikkatin dağıldığında sıkılmaya alıştırmazsan, derin odaklanma anlarında da sürekli uyaran arar.',
      reflection: 'Gün içinde bildirimsiz 45 dakikalık bloklar aç.',
      pageNumber: '118',
      tags: const ['odak', 'dikkat'],
      todayKey: todayKey,
      dueImmediately: true,
    );

    store.createNote(
      sourceId: meditations.id,
      content:
          'Dış olaylar seni değil, onlara verdiğin yargı seni incitir. Bu yargıyı şu an bile geri çekmek senin elindedir.',
      reflection: 'Kontrol edemediğim şeylere tepki vermeden önce 3 saniye dur.',
      pageNumber: '84',
      tags: const ['stoacılık', 'sükunet'],
      todayKey: todayKey,
      dueImmediately: true,
    );

    // Give note2 a pin so pinned quota behavior is visible immediately.
    store.togglePin(note2.id, todayKey);

    final habit = store.createTask(
      title: '21:00\'de 10 sayfa oku (2 Dakika Kuralı)',
      linkedNoteId: note1.id,
      linkedNotePreview: 'Atomik Alışkanlıklar: "${note1.content}"',
      repeatType: RepeatType.daily,
      reminderTime: '21:00',
      alertLevel: AlertLevel.alarm,
    );
    // Seed a 5-day streak up to yesterday so streak UI & 60-day heatmap shine.
    for (var i = 5; i >= 1; i--) {
      final pastKey = addDays(todayKey, -i);
      store.recordCompletion(
        habit.id,
        pastKey,
        at: parseDateKey(pastKey).add(const Duration(hours: 21)),
      );
    }
    store.updateTask(
      habit.copyWith(
        currentStreak: 5,
        lastCompletedDate: addDays(todayKey, -1),
      ),
    );

    store.createTask(
      title: 'Sabah 45 dk telefonsuz derin çalışma bloğu',
      linkedNoteId: note3.id,
      linkedNotePreview: 'Derin Çalışma: "${note3.content}"',
      repeatType: RepeatType.weekly,
      repeatDays: const [1, 2, 3, 4, 5],
      reminderTime: '09:30',
      alertLevel: AlertLevel.standard,
    );

    store.createTask(
      title: 'Okuma köşesinden telefon şarjını kaldır',
      linkedNoteId: note2.id,
      linkedNotePreview: 'Atomik Alışkanlıklar: "${note2.content}"',
      repeatType: RepeatType.none,
      dueDateKey: todayKey,
      reminderAt: store.now().add(const Duration(hours: 2)),
    );
  }
}
