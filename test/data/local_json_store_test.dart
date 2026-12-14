import 'dart:io';

import 'package:dipnot/data/demo/demo_seed.dart';
import 'package:dipnot/data/local/local_json_store.dart';
import 'package:dipnot/domain/models/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LocalJsonStore persists and reloads sources, notes, tasks, and settings',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('dipnot_store_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final file = File('${tempDir.path}${Platform.pathSeparator}store.json');
    final fixedNow = DateTime(2026, 12, 14, 10, 0);

    final store1 = await LocalJsonStore.open(
      file: file,
      nowProvider: () => fixedNow,
    );
    DemoSeed.seed(store1);
    store1.updateSettings(
      store1.settings.copyWith(
        themeMode: ThemeMode.dark,
        dailyCardLimit: 7,
      ),
    );
    await store1.flush();
    store1.dispose();

    expect(await file.exists(), isTrue);

    final store2 = await LocalJsonStore.open(
      file: file,
      nowProvider: () => fixedNow,
    );
    addTearDown(store2.dispose);

    expect(store2.settings.themeMode, ThemeMode.dark);
    expect(store2.settings.dailyCardLimit, 7);
    expect(store2.activeSources.length, 4); // general + 3 demo books
    expect(store2.activeNotes().length, 4);
    expect(
      store2.allActiveTasks().where((t) => t.repeatType == RepeatType.daily).length,
      1,
    );
    // Search index is populated on reload.
    expect(
      store2.searchIndex.search('2dakikakurali').length,
      1,
    );
  });
}
