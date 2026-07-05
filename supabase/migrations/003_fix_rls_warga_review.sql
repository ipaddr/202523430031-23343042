-- ============================================================
-- LaporinAja - perbaikan RLS untuk aksi review oleh warga pelapor
-- Jalankan di SQL Editor Supabase (sekali).
--
-- Masalah: saat warga pelapor meminta revisi (atau menutup laporan),
-- aplikasi meng-update `tasks` dan menambah `task_timeline`, tetapi
-- policy lama hanya mengizinkan petugas pemilik task / admin sehingga
-- update diam-diam gagal (0 baris) dan insert timeline melempar error.
-- Fix: izinkan juga warga PEMILIK LAPORAN terkait.
-- ============================================================

drop policy if exists "tasks_update" on tasks;
create policy "tasks_update" on tasks
  for update to authenticated using (
    petugas_id = auth.uid()
    or current_role_of() = 'admin'
    or exists (
      select 1 from reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );

drop policy if exists "task_timeline_insert" on task_timeline;
create policy "task_timeline_insert" on task_timeline
  for insert to authenticated with check (
    current_role_of() = 'admin'
    or exists (
      select 1 from tasks t
      where t.id = task_id and t.petugas_id = auth.uid()
    )
    or exists (
      select 1 from tasks t
      join reports r on r.id = t.report_id
      where t.id = task_id and r.user_id = auth.uid()
    )
  );
