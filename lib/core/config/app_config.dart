/// Konfigurasi environment aplikasi.
///
/// Semua kredensial dibaca dari `--dart-define` agar tidak pernah ikut
/// ter-commit ke repo. Contoh menjalankan dengan Supabase asli:
///
/// ```
/// flutter run \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ... \
///   --dart-define=GEMINI_API_KEY=AIza...
/// ```
///
/// Jika SUPABASE_URL / SUPABASE_ANON_KEY kosong, aplikasi otomatis berjalan
/// dalam **mode demo** (backend in-memory dengan data contoh) sehingga seluruh
/// alur 3 role tetap bisa dicoba end-to-end tanpa koneksi apa pun.
class AppConfig {
  AppConfig._();

  // TODO: replace with real key saat deploy production.
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

  /// Mode demo aktif ketika kredensial Supabase belum diisi.
  static bool get isDemoMode => supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;

  /// Gemini Vision hanya dipanggil sungguhan jika key tersedia,
  /// selain itu AiService memakai stub. // TODO: integrate Gemini Vision
  static bool get isGeminiConfigured => geminiApiKey.isNotEmpty;

  /// Peta memakai Google Maps saat key tersedia (lewat --dart-define),
  /// selain itu fallback ke flutter_map + OpenStreetMap.
  /// Catatan: key yang sama juga wajib ada di AndroidManifest (MAPS_API_KEY
  /// di android/local.properties) agar tile peta native bisa dirender.
  static bool get isGoogleMapsConfigured => googleMapsApiKey.isNotEmpty;

  /// Kontrol simulasi GPS (uji verifikasi posisi petugas) tersedia otomatis
  /// di mode demo. Untuk menampilkannya juga di mode Supabase saat pengujian,
  /// jalankan dengan `--dart-define=GPS_SIM=true`. Di build normal biarkan
  /// mati agar alur memakai GPS asli (tetap realistis di lapangan).
  static const gpsSimEnabled = bool.fromEnvironment('GPS_SIM');

  /// True bila kontrol simulasi GPS boleh ditampilkan.
  static bool get isGpsSimAvailable => isDemoMode || gpsSimEnabled;
}
