import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../core/firebase/firebase_bootstrap.dart';

@immutable
class AuthAccountSummary {
  const AuthAccountSummary({
    required this.isSignedIn,
    required this.isFirebaseConfigured,
    this.uid,
    this.email,
    this.displayName,
    this.providerId,
  });

  final bool isSignedIn;
  final bool isFirebaseConfigured;
  final String? uid;
  final String? email;
  final String? displayName;
  final String? providerId;
}

class AuthExceptionMessage implements Exception {
  const AuthExceptionMessage(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({required this.firebaseAvailable});

  final bool firebaseAvailable;

  FirebaseAuth? get _auth => firebaseAvailable ? FirebaseAuth.instance : null;

  AuthAccountSummary currentSummary() {
    if (!firebaseAvailable) {
      return const AuthAccountSummary(
        isSignedIn: false,
        isFirebaseConfigured: false,
      );
    }
    final user = _auth?.currentUser;
    if (user == null) {
      return const AuthAccountSummary(
        isSignedIn: false,
        isFirebaseConfigured: true,
      );
    }
    final provider = user.providerData.isNotEmpty
        ? user.providerData.first.providerId
        : 'password';
    return AuthAccountSummary(
      isSignedIn: true,
      isFirebaseConfigured: true,
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      providerId: provider,
    );
  }

  Stream<AuthAccountSummary> watchSummary() {
    final auth = _auth;
    if (auth == null) {
      return Stream.value(currentSummary());
    }
    return auth.authStateChanges().map((_) => currentSummary());
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _requireAuth();
    try {
      await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthExceptionMessage(_mapFirebaseError(e));
    }
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _requireAuth();
    try {
      await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthExceptionMessage(_mapFirebaseError(e));
    }
  }

  Future<void> reauthenticateWithPassword(String password) async {
    final auth = _requireAuth();
    final user = auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthExceptionMessage('Aktif bir e-posta oturumu bulunamadı.');
    }
    try {
      final cred = EmailAuthProvider.credential(email: email, password: password);
      await user.reauthenticateWithCredential(cred);
    } on FirebaseAuthException catch (e) {
      throw AuthExceptionMessage(_mapFirebaseError(e));
    }
  }

  Future<void> signOut() async {
    await _auth?.signOut();
  }

  FirebaseAuth _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const AuthExceptionMessage(
        'Firebase henüz yapılandırılmadı. Şu an veriler cihazında yerel olarak güvenle saklanıyor.',
      );
    }
    return auth;
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' || 'invalid-credential' =>
        'E-posta veya şifre hatalı.',
      'wrong-password' => 'Şifre hatalı.',
      'email-already-in-use' => 'Bu e-posta adresi zaten kayıtlı.',
      'weak-password' => 'Şifre en az 6 karakter olmalıdır.',
      'invalid-email' => 'Geçerli bir e-posta adresi gir.',
      'too-many-requests' => 'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.',
      _ => e.message ?? 'Kimlik doğrulama sırasında bir hata oluştu.',
    };
  }
}

FirebaseAvailability availabilityFromBool(bool configured) => configured
    ? FirebaseAvailability.configured
    : FirebaseAvailability.unconfigured;
