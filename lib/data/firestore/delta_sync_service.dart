import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/note.dart';
import '../../domain/services/note_search_index.dart';
import 'firestore_mappers.dart';

const int kDeltaPageSize = 200;
const int kFullReindexThresholdDays = 25;

/// Cursor pair `(updatedAt, docId)` persisted per user for delta sync (PRD 7.4).
class SyncCursor {
  const SyncCursor({
    required this.updatedAtMillis,
    required this.docId,
  });

  final int updatedAtMillis;
  final String docId;

  Timestamp get timestamp =>
      Timestamp.fromMillisecondsSinceEpoch(updatedAtMillis);

  bool isAfterOrEqualTo(int otherMillis, String otherId) {
    if (updatedAtMillis != otherMillis) {
      return updatedAtMillis > otherMillis;
    }
    return docId.compareTo(otherId) >= 0;
  }
}

/// Implements PRD 7.4 server-timestamped delta synchronization into [NoteSearchIndex].
///
/// Key invariants:
/// - Tracks `(updatedAt, docId)` cursor so equal-timestamp documents are never skipped.
/// - Advances cursor ONLY on server-confirmed snapshots (`!metadata.hasPendingWrites`).
/// - Triggers a full reindex when last sync exceeds 25 days (before 30-day
///   tombstones are physically purged).
class DeltaSyncService {
  DeltaSyncService({
    required FirebaseFirestore firestore,
    required this.uid,
    required this.searchIndex,
    required this.prefs,
    DateTime Function()? nowProvider,
  })  : _db = firestore,
        _now = nowProvider ?? DateTime.now;

  final FirebaseFirestore _db;
  final String uid;
  final NoteSearchIndex searchIndex;
  final SharedPreferences prefs;
  final DateTime Function() _now;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _liveSubscription;

  String get _cursorTsKey => 'dipnot_sync_ts_$uid';
  String get _cursorIdKey => 'dipnot_sync_id_$uid';
  String get _lastSyncEpochKey => 'dipnot_last_sync_epoch_$uid';

  CollectionReference<Map<String, dynamic>> get _notesCol =>
      _db.collection('users').doc(uid).collection('notes');

  SyncCursor? readCursor() {
    final ts = prefs.getInt(_cursorTsKey);
    final id = prefs.getString(_cursorIdKey);
    if (ts == null || id == null || id.isEmpty) return null;
    return SyncCursor(updatedAtMillis: ts, docId: id);
  }

  Future<void> _saveCursor(SyncCursor cursor) async {
    await prefs.setInt(_cursorTsKey, cursor.updatedAtMillis);
    await prefs.setString(_cursorIdKey, cursor.docId);
    await prefs.setInt(
      _lastSyncEpochKey,
      _now().millisecondsSinceEpoch,
    );
  }

  bool needsFullReindex() {
    final lastSync = prefs.getInt(_lastSyncEpochKey);
    if (lastSync == null) return true;
    final age = _now().difference(
      DateTime.fromMillisecondsSinceEpoch(lastSync),
    );
    return age.inDays >= kFullReindexThresholdDays;
  }

  /// Performs an incremental delta sync (or full reindex when >= 25 days stale).
  Future<List<Note>> syncOnce() async {
    if (needsFullReindex()) {
      return fullReindex();
    }

    var cursor = readCursor();
    final applied = <Note>[];
    DocumentSnapshot<Map<String, dynamic>>? pageLastDoc;

    while (true) {
      Query<Map<String, dynamic>> query =
          _notesCol.orderBy('updatedAt').limit(kDeltaPageSize);

      if (pageLastDoc != null) {
        query = query.startAfterDocument(pageLastDoc);
      } else if (cursor != null) {
        query = query.startAt([cursor.timestamp]);
      }

      final snap = await query.get();
      if (snap.docs.isEmpty) break;

      SyncCursor? lastConfirmed;
      final activeCursor = cursor;
      for (final doc in snap.docs) {
        final note = FirestoreMappers.noteFromDoc(doc);
        final tsMillis = note.updatedAt.millisecondsSinceEpoch;
        if (activeCursor != null &&
            activeCursor.isAfterOrEqualTo(tsMillis, doc.id)) {
          continue;
        }

        applied.add(note);
        if (note.isDeleted) {
          searchIndex.remove(note.id);
        } else {
          searchIndex.upsert(note);
        }

        if (!doc.metadata.hasPendingWrites) {
          lastConfirmed = SyncCursor(
            updatedAtMillis: tsMillis,
            docId: doc.id,
          );
        }
      }

      if (lastConfirmed != null) {
        cursor = lastConfirmed;
        await _saveCursor(lastConfirmed);
      }

      pageLastDoc = snap.docs.last;
      if (snap.docs.length < kDeltaPageSize) break;
    }

    await prefs.setInt(_lastSyncEpochKey, _now().millisecondsSinceEpoch);
    return applied;
  }

  /// Clears local index & cursor and rebuilds from active non-deleted notes.
  Future<List<Note>> fullReindex() async {
    searchIndex.clear();
    await prefs.remove(_cursorTsKey);
    await prefs.remove(_cursorIdKey);

    final applied = <Note>[];
    DocumentSnapshot<Map<String, dynamic>>? lastDoc;
    SyncCursor? latestConfirmed;

    while (true) {
      Query<Map<String, dynamic>> query = _notesCol
          .where('isDeleted', isEqualTo: false)
          .orderBy('updatedAt')
          .limit(kDeltaPageSize);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }

      final snap = await query.get();
      if (snap.docs.isEmpty) break;

      for (final doc in snap.docs) {
        final note = FirestoreMappers.noteFromDoc(doc);
        applied.add(note);
        searchIndex.upsert(note);
        if (!doc.metadata.hasPendingWrites) {
          latestConfirmed = SyncCursor(
            updatedAtMillis: note.updatedAt.millisecondsSinceEpoch,
            docId: doc.id,
          );
        }
      }

      lastDoc = snap.docs.last;
      if (snap.docs.length < kDeltaPageSize) break;
    }

    if (latestConfirmed != null) {
      await _saveCursor(latestConfirmed);
    } else {
      await prefs.setInt(_lastSyncEpochKey, _now().millisecondsSinceEpoch);
    }

    return applied;
  }

  /// Attaches a live delta snapshot listener while the app is in foreground.
  void startListening({void Function(List<Note> updated)? onBatch}) {
    stopListening();
    var cursor = readCursor();

    Query<Map<String, dynamic>> query = _notesCol.orderBy('updatedAt');
    if (cursor != null) {
      query = query.startAt([cursor.timestamp]);
    }

    _liveSubscription = query.snapshots().listen((snap) async {
      if (snap.docs.isEmpty) return;
      final changed = <Note>[];
      SyncCursor? latestConfirmed;

      final activeCursor = cursor;
      for (final doc in snap.docs) {
        final note = FirestoreMappers.noteFromDoc(doc);
        final tsMillis = note.updatedAt.millisecondsSinceEpoch;
        if (activeCursor != null &&
            activeCursor.isAfterOrEqualTo(tsMillis, doc.id)) {
          continue;
        }
        changed.add(note);
        if (note.isDeleted) {
          searchIndex.remove(note.id);
        } else {
          searchIndex.upsert(note);
        }
        if (!doc.metadata.hasPendingWrites) {
          latestConfirmed = SyncCursor(
            updatedAtMillis: tsMillis,
            docId: doc.id,
          );
        }
      }

      if (latestConfirmed != null) {
        cursor = latestConfirmed;
        await _saveCursor(latestConfirmed);
      }
      if (changed.isNotEmpty) {
        onBatch?.call(changed);
      }
    });
  }

  Future<void> stopListening() async {
    await _liveSubscription?.cancel();
    _liveSubscription = null;
  }
}
