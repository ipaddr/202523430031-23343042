// SNAPSHOT COMMIT 43 — Moving to Bloc for Routing and Dialogs (28:52:45)
// Salin ke: lib/constants/routes.dart
//
// Perubahan: route auth (login/register/notes/verify) DIHAPUS — perpindahan
// layar auth kini ditentukan oleh AuthState, bukan named route. Yang tersisa
// hanya route untuk membuka editor catatan.

const createUpdateNoteRoute = '/notes/create-update-note/';
