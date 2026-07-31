// SNAPSHOT COMMIT 25 — Auth Service (14:52:21)
// Salin ke: lib/services/auth/auth_provider.dart
//
// Kontrak (interface) yang HARUS dipenuhi oleh setiap penyedia auth:
//   - FirebaseAuthProvider (produksi, commit 25)
//   - MockAuthProvider (testing, commit 27)
// View memanggil kontrak ini lewat AuthService, bukan Firebase langsung.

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
}
