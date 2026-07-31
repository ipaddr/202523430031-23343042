// SNAPSHOT COMMIT 41 — Converting our Auth Process to Bloc (26:24:31)
// Salin ke: lib/services/auth/bloc/auth_event.dart
//
// Semua "hal yang terjadi" di alur auth diwakili satu event. View mengirim
// event ini ke AuthBloc lewat context.read<AuthBloc>().add(...).

import 'package:flutter/foundation.dart' show immutable;

@immutable
abstract class AuthEvent {
  const AuthEvent();
}

class AuthEventInitialize extends AuthEvent {
  const AuthEventInitialize();
}

class AuthEventLogIn extends AuthEvent {
  final String email;
  final String password;
  const AuthEventLogIn(this.email, this.password);
}

class AuthEventShouldRegister extends AuthEvent {
  const AuthEventShouldRegister();
}

class AuthEventRegister extends AuthEvent {
  final String email;
  final String password;
  const AuthEventRegister(this.email, this.password);
}

class AuthEventSendEmailVerification extends AuthEvent {
  const AuthEventSendEmailVerification();
}

class AuthEventLogOut extends AuthEvent {
  const AuthEventLogOut();
}
