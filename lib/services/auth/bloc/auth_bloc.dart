// SNAPSHOT COMMIT 41 — Converting our Auth Process to Bloc (26:24:31)
// Salin ke: lib/services/auth/bloc/auth_bloc.dart
//
// Otak alur auth. Menerima AuthEvent -> memanggil AuthProvider -> emit AuthState.
// Provider di-inject lewat constructor (jadi tetap bisa di-mock untuk test).
// Exception di-catch ringan dulu (kembali ke LoggedOut tanpa pesan); penanganan
// error yang tampil ke user ditambahkan di commit 42.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_notes/services/auth/auth_provider.dart';
import 'package:my_notes/services/auth/bloc/auth_event.dart';
import 'package:my_notes/services/auth/bloc/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(AuthProvider provider) : super(const AuthStateUninitialized()) {
    // initialize: cek apakah sudah ada user yang login
    on<AuthEventInitialize>((event, emit) async {
      await provider.initialize();
      final user = provider.currentUser;
      if (user == null) {
        emit(const AuthStateLoggedOut());
      } else if (!user.isEmailVerified) {
        emit(const AuthStateNeedsVerification());
      } else {
        emit(AuthStateLoggedIn(user));
      }
    });

    // pindah ke layar register
    on<AuthEventShouldRegister>((event, emit) {
      emit(const AuthStateRegistering());
    });

    // register user baru
    on<AuthEventRegister>((event, emit) async {
      try {
        await provider.createUser(
          email: event.email,
          password: event.password,
        );
        await provider.sendEmailVerification();
        emit(const AuthStateNeedsVerification());
      } on Exception {
        emit(const AuthStateLoggedOut());
      }
    });

    // kirim ulang email verifikasi
    on<AuthEventSendEmailVerification>((event, emit) async {
      await provider.sendEmailVerification();
      emit(state);
    });

    // login
    on<AuthEventLogIn>((event, emit) async {
      try {
        final user = await provider.logIn(
          email: event.email,
          password: event.password,
        );
        if (!user.isEmailVerified) {
          emit(const AuthStateNeedsVerification());
        } else {
          emit(AuthStateLoggedIn(user));
        }
      } on Exception {
        emit(const AuthStateLoggedOut());
      }
    });

    // logout
    on<AuthEventLogOut>((event, emit) async {
      await provider.logOut();
      emit(const AuthStateLoggedOut());
    });
  }
}
