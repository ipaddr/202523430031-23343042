// SNAPSHOT COMMIT 41 — Converting our Auth Process to Bloc (26:24:31)
// Salin ke: lib/services/auth/bloc/auth_state.dart
//
// Tiap kemungkinan "layar/kondisi" auth diwakili satu state. main memilih view
// berdasarkan state ini. Versi dasar — field exception & isLoading ditambahkan
// di commit 42 & 44.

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
  const AuthStateRegistering();
}

class AuthStateLoggedIn extends AuthState {
  final AuthUser user;
  const AuthStateLoggedIn(this.user);
}

class AuthStateNeedsVerification extends AuthState {
  const AuthStateNeedsVerification();
}

class AuthStateLoggedOut extends AuthState {
  const AuthStateLoggedOut();
}
