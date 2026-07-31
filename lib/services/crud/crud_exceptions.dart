// SNAPSHOT COMMIT 28 — CRUD Local Storage (17:43:42)
// Salin ke: lib/services/crud/crud_exceptions.dart
//
// Pola yang sama seperti auth_exceptions.dart: tiap kegagalan operasi database
// diwakili tipe exception sendiri, jadi pemanggil bisa `on ...Exception catch`
// dengan jelas alih-alih menebak-nebak error string.

// Level database
class DatabaseAlreadyOpenException implements Exception {}

class UnableToGetDocumentsDirectoryException implements Exception {}

class DatabaseIsNotOpenException implements Exception {}

// CRUD user
class CouldNotDeleteUserException implements Exception {}

class UserAlreadyExistsException implements Exception {}

class CouldNotFindUserException implements Exception {}

// CRUD note
class CouldNotDeleteNoteException implements Exception {}

class CouldNotFindNoteException implements Exception {}

class CouldNotUpdateNoteException implements Exception {}
