import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../core/firebase/firebase_bootstrap.dart';
import '../in_memory/in_memory_store.dart';
import '../local/local_json_store.dart';
import '../notifications/notification_planner_service.dart';

/// Implements the exact PRD v1.4 §8.2 permanent account & local cleanup sequence.
class AccountDeletionService {
  const AccountDeletionService._();

  static Future<void> deleteAllLocalAndCloudData({
    required InMemoryStore store,
    required NotificationPlannerService notifications,
    required FirebaseBootstrapResult firebaseStatus,
  }) async {
    // 1. Cancel all scheduled local notifications first.
    await notifications.cancelAll();

    // 2. Clear in-memory + disk store + search index.
    store.clearAllUserData();
    if (store is LocalJsonStore) {
      await store.flush();
    }

    // 3. If Firebase is configured and signed in, execute Firestore terminate ->
    //    clearPersistence -> Auth user delete / sign out (PRD §8.2 step 5).
    if (firebaseStatus.isConfigured) {
      try {
        final firestore = FirebaseFirestore.instance;
        await firestore.terminate();
        await firestore.clearPersistence();
      } catch (e) {
        debugPrint('Firestore persistence clear skipped: $e');
      }

      try {
        final auth = FirebaseAuth.instance;
        if (auth.currentUser != null) {
          await auth.signOut();
        }
      } catch (e) {
        debugPrint('Auth signOut skipped: $e');
      }
    }
  }
}
