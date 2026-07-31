// SNAPSHOT COMMIT 45 — Final Touches Before App Release (29:48:31)
// Salin ke: lib/services/auth/auth_provider.dart
//
// Perubahan: tambah kontrak sendPasswordReset untuk fitur lupa password.

import 'package:my_notes/services/auth/auth_user.dart';

abstract class AuthProvider {
  Future<void> initialize();

  AuthUser? get currentUser;

  Future<AuthUser> logIn({
    required String email,
    required String password,
  });

  Future<AuthUser> createUser({
    required String email,
    required String password,
  });

  Future<void> logOut();

  Future<void> sendEmailVerification();

  Future<void> sendPasswordReset({required String toEmail});
}
