-- ============================================================
-- LaporinAja - perketat RLS insert notifikasi
-- Jalankan di SQL Editor Supabase (sekali; aman diulang).
--
-- Masalah: policy lama `with check (true)` membiarkan user login
-- mana pun menyisipkan notifikasi palsu ke user lain (spam/phishing).
--
-- Pola pengirim yang sah di aplikasi:
--   - admin & petugas: mengirim notifikasi proses ke pihak terkait
--   - warga: hanya mengirim notifikasi yang menunjuk laporan miliknya
--     (mis. "laporan baru masuk" ke admin saat membuat laporan)
--
-- Catatan produksi: solusi ideal jangka panjang adalah memindahkan
-- pembuatan notifikasi ke trigger database / Edge Function sehingga
-- klien tidak menulis tabel ini sama sekali.
-- ============================================================

drop policy if exists "notifications_insert" on notifications;
create policy "notifications_insert" on notifications
  for insert to authenticated with check (
    current_role_of() in ('admin', 'petugas')
    or exists (
      select 1 from reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );
