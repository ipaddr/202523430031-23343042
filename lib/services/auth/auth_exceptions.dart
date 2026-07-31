// SNAPSHOT COMMIT 25 — Auth Service (14:52:21)
// Salin ke: lib/services/auth/auth_exceptions.dart
//
// Exception milik kita sendiri. Kode error string dari Firebase
// (mis. 'user-not-found') diterjemahkan jadi tipe exception ini di
// firebase_auth_provider.dart, sehingga view hanya perlu tahu exception kita.

// Login exceptions
class UserNotFoundAuthException implements Exception {}

class WrongPasswordAuthException implements Exception {}

// Register exceptions
class WeakPasswordAuthException implements Exception {}

class EmailAlreadyInUseAuthException implements Exception {}

class InvalidEmailAuthException implements Exception {}

// Generic exceptions
class GenericAuthException implements Exception {}

class UserNotLoggedInAuthException implements Exception {}
