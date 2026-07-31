// SNAPSHOT COMMIT 36 — Protecting NotesService with Current User (23:14:12)
// Salin ke: lib/services/auth/auth_user.dart
//
// Perubahan: AuthUser kini membawa `id` (UID Firebase) & `email`, bukan hanya
// isEmailVerified. Dengan begitu identitas user mengalir lewat abstraksi kita
// sendiri — view tidak perlu menyentuh FirebaseAuth lagi. `id` juga jadi
// penanda pemilik catatan saat pindah ke Firestore (commit 37-38).

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  final String id;
  final String email;
  final bool isEmailVerified;

  const AuthUser({
    required this.id,
    required this.email,
    required this.isEmailVerified,
  });

  factory AuthUser.fromFirebase(User user) => AuthUser(
        id: user.uid,
        email: user.email!,
        isEmailVerified: user.emailVerified,
      );
}
