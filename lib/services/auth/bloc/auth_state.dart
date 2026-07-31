// SNAPSHOT COMMIT 44 — Loading Screens (28:58:23)
// Salin ke: lib/services/auth/bloc/auth_state.dart
//
// Perubahan: tiap state kini punya isLoading + loadingText (dipakai main untuk
// menampilkan/menyembunyikan LoadingScreen). AuthStateLoggedOut memakai
// Equatable (sebagai mixin) supaya perbandingan state berbasis NILAI (props) —
// transisi isLoading true->false pada tipe state yang sama tetap terdeteksi.

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:my_notes/services/auth/auth_user.dart';

@immutable
abstract class AuthState {
  final bool isLoading;
  final String? loadingText;
  const AuthState({
    required this.isLoading,
    this.loadingText = 'Tunggu sebentar...',
  });
}

class AuthStateUninitialized extends AuthState {
  const AuthStateUninitialized({required super.isLoading});
}

class AuthStateRegistering extends AuthState {
  final Exception? exception;
  const AuthStateRegistering({
    required this.exception,
    required super.isLoading,
  });
}

class AuthStateLoggedIn extends AuthState {
  final AuthUser user;
  const AuthStateLoggedIn({
    required this.user,
    required super.isLoading,
  });
}

class AuthStateNeedsVerification extends AuthState {
  const AuthStateNeedsVerification({required super.isLoading});
}

class AuthStateLoggedOut extends AuthState with Equatable {
  final Exception? exception;
  const AuthStateLoggedOut({
    required this.exception,
    required super.isLoading,
    super.loadingText,
  });

  @override
  List<Object?> get props => [exception, isLoading];
}
