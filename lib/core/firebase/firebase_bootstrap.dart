import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

enum FirebaseAvailability {
  configured,
  unconfigured,
}

class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({
    required this.availability,
    this.errorMessage,
  });

  final FirebaseAvailability availability;
  final String? errorMessage;

  bool get isConfigured => availability == FirebaseAvailability.configured;
}

/// Safely attempts Firebase initialization so local offline-first mode works
/// seamlessly even before `flutterfire configure` is executed.
class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static Future<FirebaseBootstrapResult> tryInitialize({
    FirebaseOptions? options,
  }) async {
    try {
      if (Firebase.apps.isNotEmpty) {
        return const FirebaseBootstrapResult(
          availability: FirebaseAvailability.configured,
        );
      }
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        await Firebase.initializeApp();
      }
      return const FirebaseBootstrapResult(
        availability: FirebaseAvailability.configured,
      );
    } catch (e) {
      debugPrint(
        'Firebase config not active yet (running offline-first local mode): $e',
      );
      return FirebaseBootstrapResult(
        availability: FirebaseAvailability.unconfigured,
        errorMessage: e.toString(),
      );
    }
  }
}
