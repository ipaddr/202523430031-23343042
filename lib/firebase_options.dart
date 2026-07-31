// STUB firebase_options.dart — GANTI dengan hasil `flutterfire configure`
// (nilai di sini dummy; hanya agar project compile). File asli berisi API key
// Firebase project-MU sendiri.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'stub-api-key',
    appId: 'stub-app-id',
    messagingSenderId: 'stub-sender-id',
    projectId: 'stub-project-id',
  );
}
