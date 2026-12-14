import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../in_memory/in_memory_store.dart';

/// Offline-first durable store backed by an atomic JSON file on disk.
///
/// Wraps [InMemoryStore] so UI, Riverpod providers, and tests share identical
/// synchronous reads/writes while persisting changes locally across restarts.
class LocalJsonStore extends InMemoryStore {
  LocalJsonStore._({
    required this._file,
    super.nowProvider,
  }) {
    addListener(_schedulePersist);
  }

  final File _file;
  Timer? _saveTimer;
  Future<void> _pendingWrite = Future.value();

  static Future<LocalJsonStore> open({
    File? file,
    DateTime Function()? nowProvider,
  }) async {
    final targetFile = file ?? await _defaultStoreFile();
    final store = LocalJsonStore._(
      file: targetFile,
      nowProvider: nowProvider,
    );
    await store.reloadFromDisk();
    return store;
  }

  static Future<File> _defaultStoreFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}dipnot_store_v1.json');
  }

  Future<void> reloadFromDisk() async {
    try {
      if (!await _file.exists()) return;
      final raw = await _file.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        loadFromSnapshotJson(decoded);
      }
    } catch (e) {
      debugPrint('LocalJsonStore reload error: $e');
    }
  }

  void _schedulePersist() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), () {
      flush();
    });
  }

  /// Flushes any pending state to disk atomically (write temp file + rename).
  Future<void> flush() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final payload = jsonEncode(toSnapshotJson());
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _file.parent.create(recursive: true);
        final tempFile = File('${_file.path}.tmp');
        await tempFile.writeAsString(payload, flush: true);
        if (await _file.exists()) {
          await _file.delete();
        }
        await tempFile.rename(_file.path);
      } catch (e) {
        debugPrint('LocalJsonStore flush error: $e');
      }
    });
    return _pendingWrite;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    removeListener(_schedulePersist);
    super.dispose();
  }
}
