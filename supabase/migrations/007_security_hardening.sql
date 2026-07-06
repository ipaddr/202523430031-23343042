-- ============================================================
-- LaporinAja - pengerasan keamanan (hasil security review)
-- Jalankan di SQL Editor Supabase (sekali; aman diulang).
-- ============================================================

-- ── 1. KRITIS: cegah eskalasi hak akses lewat tabel profiles ──
-- Policy lama membolehkan user update BARIS profilnya tanpa batas kolom,
-- sehingga lewat API langsung ia bisa `set role='admin'` / memalsukan
-- reputation_score / is_active. Batasi kolom yang boleh diubah user biasa
-- ke name/phone/avatar_url saja (privilege level kolom).
--
-- Kolom sensitif (role, is_active, *_count, dll) hanya bisa diubah lewat
-- fungsi SECURITY DEFINER (trigger statistik) atau manual di SQL Editor.
revoke update on profiles from authenticated;
grant update (name, phone, avatar_url) on profiles to authenticated;

-- ── 2. TINGGI: hilangkan RPC adjust_upvote_count yang bisa disalahgunakan ──
-- Fungsi security-definer itu ter-ekspos sebagai RPC PostgREST sehingga
-- user bisa memanggilnya dengan p_delta bebas untuk menggelembungkan/
-- menyabotase dukungan laporan mana pun. Ganti dengan trigger yang
-- menghitung dari baris report_upvotes yang benar-benar ada (terikat RLS
-- insert/delete = user_id = auth.uid()).
create or replace function sync_upvote_count()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    update reports set upvote_count = upvote_count + 1
      where id = new.report_id;
  elsif tg_op = 'DELETE' then
    update reports set upvote_count = greatest(0, upvote_count - 1)
      where id = old.report_id;
  end if;
  return null;
end;
$$;

drop trigger if exists trg_sync_upvote_count on report_upvotes;
create trigger trg_sync_upvote_count
  after insert or delete on report_upvotes
  for each row execute function sync_upvote_count();

-- Hapus RPC lama agar tidak bisa dipanggil klien lagi.
drop function if exists adjust_upvote_count(uuid, int);
