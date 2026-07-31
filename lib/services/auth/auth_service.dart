// SNAPSHOT COMMIT 25 — Auth Service (14:52:21)
// Salin ke: lib/services/auth/auth_service.dart
//
// Titik masuk tunggal untuk view. AuthService JUGA implements AuthProvider,
// tapi ia tidak melakukan pekerjaan sendiri: semua diteruskan (delegate) ke
// `provider` yang di-inject lewat constructor.
//
// Inilah inti Dependency Injection: yang menentukan provider mana yang dipakai
// adalah pihak yang membuat AuthService, bukan AuthService itu sendiri.
//   - AuthService.firebase()          -> pakai FirebaseAuthProvider (produksi)
//   - AuthService(MockAuthProvider()) -> pakai mock (testing, commit 27)
// BELUM dipakai view di commit ini — migrasi view dilakukan di commit 26.

import 'package:my_notes/services/auth/auth_provider.dart';
import 'package:my_notes/services/auth/auth_user.dart';
import 'package:my_notes/services/auth/firebase_auth_provider.dart';

class AuthService implements AuthProvider {
  final AuthProvider provider;

  const AuthService(this.provider);

  factory AuthService.firebase() => AuthService(FirebaseAuthProvider());

  @override
  Future<void> initialize() => provider.initialize();

  @override
  AuthUser? get currentUser => provider.currentUser;

  @override
  Future<AuthUser> logIn({
    required String email,
    required String password,
  }) =>
      provider.logIn(
        email: email,
        password: password,
      );

  @override
  Future<AuthUser> createUser({
    required String email,
    required String password,
  }) =>
      provider.createUser(
        email: email,
        password: password,
      );

  @override
  Future<void> logOut() => provider.logOut();

  @override
  Future<void> sendEmailVerification() => provider.sendEmailVerification();
}
