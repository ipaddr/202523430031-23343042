// SNAPSHOT COMMIT 37 — Writing Notes to Cloud Firestore (23:40:44)
// Salin ke: lib/services/cloud/cloud_storage_exceptions.dart
//
// Exception CRUD untuk penyimpanan cloud. Semua mewarisi CloudStorageException
// supaya bisa ditangkap secara umum bila perlu.

class CloudStorageException implements Exception {
  const CloudStorageException();
}

// C dalam CRUD
class CouldNotCreateNoteException extends CloudStorageException {}

// R dalam CRUD
class CouldNotGetAllNotesException extends CloudStorageException {}

// U dalam CRUD
class CouldNotUpdateNoteException extends CloudStorageException {}

// D dalam CRUD
class CouldNotDeleteNoteException extends CloudStorageException {}
