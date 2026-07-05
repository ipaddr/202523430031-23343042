/// Push notification (Firebase Cloud Messaging) - **fase 9**.
///
/// Notifikasi in-app sudah berjalan penuh lewat tabel `notifications`
/// (lihat NotificationRepository). Service ini adalah titik sambung FCM:
///
/// // TODO: integrate FCM
/// 1. Tambah dependency `firebase_core`, `firebase_messaging`,
///    `flutter_local_notifications` di pubspec.yaml.
/// 2. Tambahkan google-services.json (Android) / GoogleService-Info.plist (iOS).
/// 3. Panggil [NotificationService.init] dari main().
/// 4. Simpan device token ke tabel `profiles` (kolom fcm_token) dan kirim
///    push dari Supabase Edge Function pada event yang sama dengan
///    insert `notifications`.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  bool get isConfigured => false;

  Future<void> init() async {
    // Stub - FCM belum dikonfigurasi. Notifikasi in-app tetap berfungsi.
  }

  Future<String?> deviceToken() async => null;
}
