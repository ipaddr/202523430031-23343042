# LaporinAja

Aplikasi mobile (Flutter) pelaporan kerusakan fasilitas umum — jalan, lampu jalan, drainase, sampah, taman — yang menghubungkan **tiga role dalam satu aplikasi**:

| Role | Kemampuan |
| --- | --- |
| **Warga** | Buat laporan 3 langkah (foto → lokasi GPS → kirim), pantau timeline, upvote, konfirmasi hasil perbaikan, beri rating bintang |
| **Petugas lapangan** | Terima tugas, navigasi ke lokasi, update progres, selesaikan dengan foto sebelum/sesudah + verifikasi GPS, ajukan kendala |
| **Admin dinas** | Dashboard statistik, verifikasi & assign laporan ke petugas, review hasil kerja, peta heatmap |

Siklus tertutup: warga melapor → admin menugaskan → petugas mengerjakan → **warga mengonfirmasi lebih dulu, lalu admin menyetujui** → laporan terkunci `Selesai` → warga lain ikut menilai (rating ⭐).

---

## Cara menjalankan

### Mode demo (tanpa konfigurasi apa pun) ✅

```bash
flutter pub get
flutter run
```

Tanpa kredensial Supabase, aplikasi otomatis memakai **backend demo in-memory** yang sudah berisi data contoh (termasuk foto laporan yang sesuai konteks) sehingga seluruh alur 3 role bisa dicoba end-to-end.

**Akun demo** (password semua: `demo123`):

| Role | Email | No. HP |
| --- | --- | --- |
| Warga | `warga@demo.id` | 081234567890 |
| Petugas | `petugas@demo.id` | 081311112222 |
| Admin dinas | `admin@demo.id` | 081355556666 |

> Di layar login mode demo ada kartu shortcut untuk mengisi akun otomatis.
> Catatan: data demo di-reset setiap aplikasi dimulai ulang.

### Mode Supabase (backend asli)

1. Buat project di [supabase.com](https://supabase.com).
2. Jalankan **berurutan** file di `supabase/migrations/` lewat SQL Editor:

   | File | Isi | Wajib? |
   | --- | --- | --- |
   | `001_init.sql` | Skema + RLS + trigger + storage bucket + realtime | ✅ |
   | `002_seed_demo.sql` | Data contoh (7 laporan, 5 tugas, notifikasi) — **buat dulu 5 akun** di Authentication (lihat komentar di file) | opsional |
   | `003_fix_rls_warga_review.sql` | Izinkan warga pelapor update task saat konfirmasi/revisi | ✅ |
   | `004_report_ratings.sql` | Tabel rating + seed 2 penilaian contoh | ✅ |
   | `005_update_seed_images.sql` | Foto seed kontekstual (Wikimedia Commons) | opsional, setelah 002 |
   | `006_harden_notifications_rls.sql` | Tutup celah insert notifikasi palsu | ✅ |
   | `007_security_hardening.sql` | Kunci kolom `profiles` (cegah self-promote ke admin) + trigger upvote menggantikan RPC | ✅ |

3. Jalankan dengan kredensial:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ... \
  --dart-define=GEMINI_API_KEY=AIza...   # opsional; tanpa ini klasifikasi pakai ML Kit on-device
```

Login warga memakai No. HP + password (di balik layar dipetakan ke email sintetis `08xx@warga.laporinaja.app` agar tidak butuh provider SMS). Akun seed dari `002` login memakai **email** + `demo123`.

### Flag pengujian (opsional)

- `--dart-define=GPS_SIM=true` — memunculkan toggle simulasi GPS di layar "Selesaikan Tugas" (ON = posisi di titik laporan → verifikasi lulus; OFF = ~2,2 km → diblokir). Tanpa flag ini, mode Supabase memakai **GPS asli** — set lokasi lewat Extended Controls emulator untuk menguji.

---

## Arsitektur

```text
lib/
├── main.dart                    # init (intl, Supabase opsional, prefs) + ProviderScope
├── core/
│   ├── config/app_config.dart   # --dart-define; mode demo, Gemini, Google Maps, GPS_SIM
│   ├── constants/               # kategori, status, urgensi, aturan bisnis (radius GPS 50m, SLA, dll)
│   ├── router/app_router.dart   # go_router + redirect berbasis role (3 StatefulShellRoute)
│   ├── theme/app_theme.dart     # design token warna & ThemeData
│   └── utils/                   # verifikasi GPS, kompresi foto, antrian offline, formatter
├── data/
│   ├── models/                  # user, report, task, task_photo, escalation, review, rating, notification
│   └── services/
│       ├── repositories.dart    # kontrak backend (Auth/Report/Task/Notification) + aturan Workflow
│       ├── demo/                # implementasi in-memory (mode demo) + seed data
│       ├── supabase_service.dart# implementasi Supabase: auth, laporan, rating, notifikasi, storage
│       ├── task_service.dart    # implementasi Supabase: tugas, foto bukti, kendala, review
│       ├── location_service.dart, ai_service.dart, notification_service.dart
├── providers/                   # Riverpod: auth, report (form 3 langkah), task (selesaikan tugas), admin, notifikasi
└── presentation/
    ├── screens/  (auth, common, warga, petugas, admin)
    └── widgets/  (common, report, task, map)
```

Pola state management (Riverpod):

- `StreamProvider` — data realtime (laporan, tugas, timeline, notifikasi)
- `StateNotifierProvider` — form multi-step (buat laporan, selesaikan tugas) & auth
- `StateProvider` — filter UI sederhana
- `FutureProvider.autoDispose` — data fetch-sekali (review, rating, foto) agar selalu segar antar layar/login
- Semua layar menangani state **loading / error / empty** (lihat `AsyncValueView`, `EmptyState`, `ListSkeleton`).

## Keputusan teknis penting

- **Mode demo otomatis** — `AppConfig.isDemoMode` memilih repository in-memory saat `SUPABASE_URL` kosong, sehingga aplikasi selalu bisa didemokan.
- **Peta hybrid**: `google_maps_flutter` dipakai otomatis saat `GOOGLE_MAPS_API_KEY` di-set (plus `MAPS_API_KEY` di `android/local.properties` untuk manifest native); tanpa key fallback ke `flutter_map` + OpenStreetMap yang gratis. Widget tunggal: `report_map_view.dart`.
- **Klasifikasi foto hybrid (3 lapis)**: Gemini Vision (bila `GEMINI_API_KEY` valid) → **Google ML Kit on-device** (gratis, offline, tanpa key) → manual. Hasil ML Kit ditandai "Deteksi on-device" di UI.
- **Urutan verifikasi**: warga pelapor **wajib konfirmasi lebih dulu**, baru tombol "Setujui" admin terbuka (guard di UI + repository). Menjamin penutupan laporan selalu oleh admin (sesuai RLS).
- **Rating hasil perbaikan**: tabel `report_ratings` — bintang 1–5 + komentar oleh warga mana pun pada laporan `done`, satu rating per warga (upsert), tampil rata-rata + daftar penilai.
- **Verifikasi GPS petugas**: `Geolocator.distanceBetween`, radius toleransi `AppConstants.gpsVerificationRadiusMeters` (50 m). Submit hasil kerja **diblokir** jika di luar radius.
- **Kebijakan penutupan laporan**: `AppConstants.doneRequiresBothApprovals = true` → butuh persetujuan admin **dan** konfirmasi warga (mudah diubah).
- **Offline-first (laporan)**: draft yang gagal terkirim masuk antrian `shared_preferences` dan dikirim ulang otomatis saat koneksi kembali (`connectivity_plus`).
- **Kompresi foto**: `image_picker` dengan `maxWidth 1280` + `quality 70` (target < 2 MB).
- **Push notification (FCM)**: fase 9 — stub di `notification_service.dart`; notifikasi in-app sudah berfungsi penuh lewat tabel `notifications` (RLS insert diperketat di migration 006).
- **Ikon & splash**: `flutter_launcher_icons` + `flutter_native_splash` (aset di `assets/icon/`, regenerasi: `dart run flutter_launcher_icons` dan `dart run flutter_native_splash:create`).

## Status fase build (sesuai brief §12)

- [x] 1. Setup dasar (pubspec, struktur, tema, konstanta, SQL migration)
- [x] 2. Auth & role routing (3 shell + redirect go_router)
- [x] 3. Warga — alur buat laporan 3 langkah
- [x] 4. Warga — beranda, peta, laporan saya, timeline, upvote
- [x] 5. Admin — kelola laporan & assign petugas
- [x] 6. Petugas — alur lengkap (navigasi, progres, dual foto + GPS, kendala)
- [x] 7. Admin — verifikasi selesai (approve / minta revisi, setelah konfirmasi warga)
- [x] 8. Warga — konfirmasi hasil, penutupan status `done`, rating ⭐
- [~] 9. Notifikasi — in-app selesai; push FCM menyusul
- [x] 10. Polish — klasifikasi AI on-device (ML Kit) ✔, offline queue ✔, heatmap ✔, skor kinerja petugas ✔, ekspor CSV ✔, ikon & splash ✔

## Penyempurnaan UX

- Pull-to-refresh di semua list utama (beranda, laporan saya, tugas, kelola, verifikasi, dashboard)
- Pencarian teks di "Laporan Saya" dan "Kelola Laporan"
- Pagination "Muat lebih banyak" 20 item/halaman (beranda & kelola laporan)
- Tombol "lokasi saya" + marker posisi user di peta warga
- Tugas petugas diurutkan dari deadline SLA terdekat
- Foto bukti sebelum/sesudah tampil di detail tugas petugas
- Seksi "Kendala terbuka" di dashboard admin (tugas terblokir + alasan kendala)
- Semua foto bisa dibuka fullscreen dengan pinch-zoom
- Ekspor CSV laporan (menu profil admin) — terbuka di Excel/Google Sheets
- Foto seed sesuai konteks laporan (Wikimedia Commons, termasuk foto asli Indonesia)

## Testing

```bash
flutter analyze   # 0 issue
flutter test      # widget test login + unit test aturan bisnis
```

Unit test (`test/business_rules_test.dart`) mencakup: syarat penutupan laporan (`Workflow.isDoneSatisfied`), perhitungan SLA, pemetaan label ML Kit → kategori, dan guard urutan verifikasi (admin ditolak sebelum warga konfirmasi).

Prototype UI statis sebelumnya diarsipkan di `main.dart.prototype.bak`.
