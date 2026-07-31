// SNAPSHOT COMMIT 42 — Handling Auth Bloc Exceptions (27:31:17)
// Salin ke: lib/services/auth/bloc/auth_state.dart
//
// Perubahan: AuthStateLoggedOut & AuthStateRegistering kini membawa `exception`.
// View membaca exception ini lewat BlocListener untuk menampilkan error dialog.

import 'package:flutter/foundation.dart' show immutable;
import 'package:my_notes/services/auth/auth_user.dart';

@immutable
abstract class AuthState {
  const AuthState();
}

class AuthStateUninitialized extends AuthState {
  const AuthStateUninitialized();
}

class AuthStateRegistering extends AuthState {
  final Exception? exception;
  const AuthStateRegistering(this.exception);
}

class AuthStateLoggedIn extends AuthState {
  final AuthUser user;
  const AuthStateLoggedIn(this.user);
}

class AuthStateNeedsVerification extends AuthState {
  const AuthStateNeedsVerification();
}

class AuthStateLoggedOut extends AuthState {
  final Exception? exception;
  const AuthStateLoggedOut(this.exception);
}
