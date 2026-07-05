-- ============================================================
-- LaporinAja - fitur RATING hasil perbaikan fasilitas
-- Jalankan di SQL Editor Supabase (sekali; aman diulang).
--
-- Warga mana pun dapat menilai laporan berstatus `done` dengan
-- bintang 1-5 + komentar; satu rating per warga per laporan
-- (unique report_id+user_id, aplikasi memakai upsert).
-- ============================================================

create table if not exists report_ratings (
  id uuid primary key default gen_random_uuid(),
  report_id uuid references reports(id) on delete cascade not null,
  user_id uuid references profiles(id) on delete cascade not null,
  stars int not null check (stars between 1 and 5),
  comment text,
  created_at timestamptz default now(),
  unique (report_id, user_id)
);

alter table report_ratings enable row level security;

drop policy if exists "ratings_select" on report_ratings;
create policy "ratings_select" on report_ratings
  for select to authenticated using (true);

drop policy if exists "ratings_insert_own" on report_ratings;
create policy "ratings_insert_own" on report_ratings
  for insert to authenticated with check (user_id = auth.uid());

-- Upsert aplikasi butuh update untuk memperbarui rating milik sendiri.
drop policy if exists "ratings_update_own" on report_ratings;
create policy "ratings_update_own" on report_ratings
  for update to authenticated using (user_id = auth.uid());

-- ── Seed contoh: 2 rating warga pada laporan drainase yang sudah done ──
-- (r4 = '11111111-1111-1111-1111-111111110004' dari 002_seed_demo.sql)
do $$
declare
  v_warga  uuid;
  v_warga2 uuid;
  r4 uuid := '11111111-1111-1111-1111-111111110004';
begin
  select id into v_warga  from profiles where email = 'warga@demo.id';
  select id into v_warga2 from profiles where email = 'warga2@demo.id';

  if v_warga is null or v_warga2 is null
     or not exists (select 1 from reports where id = r4) then
    raise notice 'Seed rating dilewati: jalankan 002_seed_demo.sql dulu.';
    return;
  end if;

  insert into report_ratings (report_id, user_id, stars, comment, created_at)
  values
   (r4, v_warga, 5,
    'Perbaikan rapi dan cepat, air tidak meluap lagi saat hujan.',
    now() - interval '84 hours'),
   (r4, v_warga2, 4,
    'Saluran sudah lancar, semoga awet.',
    now() - interval '54 hours')
  on conflict (report_id, user_id) do update
    set stars = excluded.stars, comment = excluded.comment;

  raise notice 'Seed rating selesai: 2 penilaian pada laporan drainase (done).';
end $$;
