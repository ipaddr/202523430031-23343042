// SNAPSHOT COMMIT 25 — Auth Service (14:52:21)
// Salin ke: lib/services/auth/auth_user.dart
//
// Model user kita SENDIRI, lepas dari tipe User milik Firebase.
// Tujuannya: view tidak pernah menyentuh tipe Firebase secara langsung, jadi
// nanti mudah ganti backend (mis. ke mock saat testing di commit 27).
// @immutable + field final = objek tidak bisa diubah setelah dibuat.

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  final bool isEmailVerified;

  const AuthUser({required this.isEmailVerified});

  // Factory: ubah User bawaan Firebase menjadi AuthUser milik kita.
  factory AuthUser.fromFirebase(User user) => AuthUser(
        isEmailVerified: user.emailVerified,
      );
}
