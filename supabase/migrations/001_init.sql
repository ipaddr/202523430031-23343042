-- ============================================================
-- LaporinAja - skema database Supabase (PostgreSQL)
-- Jalankan lewat SQL Editor Supabase atau `supabase db push`.
-- ============================================================

-- ─── PROFILES (semua role) ──────────────────────────────────
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  phone text unique,
  email text,
  avatar_url text,
  role text not null default 'warga' check (role in ('warga', 'petugas', 'admin')),
  dinas_name text,                    -- diisi jika role = admin atau petugas
  reputation_score int default 0,     -- kredibilitas warga
  report_count int default 0,
  task_completed_count int default 0,
  task_avg_duration_hours numeric,
  is_active boolean default true,     -- admin bisa nonaktifkan petugas
  created_at timestamptz default now()
);

-- ─── REPORTS ────────────────────────────────────────────────
create table if not exists reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) not null,
  category text not null,
  category_label text not null,
  description text not null,
  address text not null,
  latitude double precision not null,
  longitude double precision not null,
  urgency text not null default 'medium' check (urgency in ('low','medium','high')),
  status text not null default 'new' check (status in
    ('new','verified','assigned','in_progress','blocked','pending_review','done','rejected')),
  is_anonymous boolean default false,
  image_urls text[] default '{}',
  upvote_count int default 0,
  assigned_dinas text,
  assigned_petugas_id uuid references profiles(id),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- ─── REPORT TIMELINE ────────────────────────────────────────
create table if not exists report_timeline (
  id uuid primary key default gen_random_uuid(),
  report_id uuid references reports(id) on delete cascade,
  title text not null,
  description text not null,
  status text not null,
  created_at timestamptz default now()
);

-- ─── UPVOTES ────────────────────────────────────────────────
create table if not exists report_upvotes (
  report_id uuid references reports(id) on delete cascade,
  user_id uuid references profiles(id) on delete cascade,
  created_at timestamptz default now(),
  primary key (report_id, user_id)
);

-- ─── TASKS ──────────────────────────────────────────────────
create table if not exists tasks (
  id uuid primary key default gen_random_uuid(),
  report_id uuid references reports(id) not null,
  petugas_id uuid references profiles(id) not null,
  assigned_by uuid references profiles(id) not null,
  status text not null default 'assigned' check (status in
    ('assigned','in_progress','blocked','pending_review','done')),
  progress_percent int default 0 check (progress_percent in (0,25,50,75,100)),
  sla_deadline timestamptz,
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz default now()
);

-- ─── TASK PHOTOS ────────────────────────────────────────────
create table if not exists task_photos (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references tasks(id) on delete cascade,
  type text not null check (type in ('before','after')),
  image_url text not null,
  gps_latitude double precision,
  gps_longitude double precision,
  gps_verified boolean default false,
  distance_meters numeric,
  created_at timestamptz default now()
);

-- ─── TASK TIMELINE ──────────────────────────────────────────
create table if not exists task_timeline (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references tasks(id) on delete cascade,
  title text not null,
  description text not null,
  status text not null,
  created_at timestamptz default now()
);

-- ─── TASK ESCALATIONS ───────────────────────────────────────
create table if not exists task_escalations (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references tasks(id) on delete cascade,
  type text not null check (type in ('material','access','weather','other')),
  description text not null,
  image_url text,
  status text not null default 'open' check (status in ('open','resolved')),
  created_at timestamptz default now()
);

-- ─── TASK REVIEWS ───────────────────────────────────────────
create table if not exists task_reviews (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references tasks(id) on delete cascade,
  reviewer_id uuid references profiles(id) not null,
  reviewer_role text not null check (reviewer_role in ('admin','warga')),
  decision text not null check (decision in ('approved','revision_requested')),
  notes text,
  created_at timestamptz default now()
);

-- ─── NOTIFICATIONS (in-app; FCM menyusul fase 9) ────────────
create table if not exists notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade not null,
  title text not null,
  body text not null,
  type text not null default 'report_status',
  report_id uuid references reports(id) on delete cascade,
  task_id uuid references tasks(id) on delete cascade,
  is_read boolean default false,
  created_at timestamptz default now()
);

-- ============================================================
-- TRIGGER & FUNCTION
-- ============================================================

-- Buat profil otomatis saat user auth baru mendaftar.
create or replace function handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, name, phone, email, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', 'Warga Baru'),
    new.raw_user_meta_data->>'phone',
    new.email,
    'warga'
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

-- Naik/turunkan upvote_count secara atomik.
create or replace function adjust_upvote_count(p_report_id uuid, p_delta int)
returns void
language sql security definer set search_path = public
as $$
  update reports
  set upvote_count = greatest(0, upvote_count + p_delta)
  where id = p_report_id;
$$;

-- Statistik petugas ketika task selesai.
create or replace function update_petugas_stats()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  duration_hours numeric;
begin
  if new.status = 'done' and old.status is distinct from 'done' then
    duration_hours := extract(epoch from (new.completed_at - new.started_at)) / 3600;
    update profiles p set
      task_completed_count = p.task_completed_count + 1,
      task_avg_duration_hours = case
        when p.task_avg_duration_hours is null then duration_hours
        else ((p.task_avg_duration_hours * p.task_completed_count) + coalesce(duration_hours, 0))
             / (p.task_completed_count + 1)
      end
    where p.id = new.petugas_id;
  end if;
  return new;
end;
$$;

drop trigger if exists on_task_done on tasks;
create trigger on_task_done
  after update on tasks
  for each row execute function update_petugas_stats();

-- report_count warga saat membuat laporan.
create or replace function increment_report_count()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  update profiles set report_count = report_count + 1 where id = new.user_id;
  return new;
end;
$$;

drop trigger if exists on_report_created on reports;
create trigger on_report_created
  after insert on reports
  for each row execute function increment_report_count();

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================

alter table profiles enable row level security;
alter table reports enable row level security;
alter table report_timeline enable row level security;
alter table report_upvotes enable row level security;
alter table tasks enable row level security;
alter table task_photos enable row level security;
alter table task_timeline enable row level security;
alter table task_escalations enable row level security;
alter table task_reviews enable row level security;
alter table notifications enable row level security;

-- Helper: role user aktif.
create or replace function current_role_of()
returns text
language sql stable security definer set search_path = public
as $$
  select role from profiles where id = auth.uid();
$$;

-- PROFILES: semua user login bisa lihat profil (untuk nama pelapor/petugas);
-- hanya pemilik yang bisa update datanya sendiri.
create policy "profiles_select" on profiles
  for select to authenticated using (true);
create policy "profiles_update_own" on profiles
  for update to authenticated using (id = auth.uid());

-- REPORTS: publik bagi user login; warga insert miliknya;
-- pemilik/admin/petugas yang ditugaskan boleh update.
create policy "reports_select" on reports
  for select to authenticated using (true);
create policy "reports_insert_own" on reports
  for insert to authenticated with check (user_id = auth.uid());
create policy "reports_update" on reports
  for update to authenticated using (
    user_id = auth.uid()
    or current_role_of() = 'admin'
    or assigned_petugas_id = auth.uid()
  );

-- REPORT TIMELINE: terlihat semua; insert oleh pihak terkait.
create policy "report_timeline_select" on report_timeline
  for select to authenticated using (true);
create policy "report_timeline_insert" on report_timeline
  for insert to authenticated with check (
    current_role_of() in ('admin', 'petugas')
    or exists (
      select 1 from reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );

-- UPVOTES: kelola milik sendiri.
create policy "upvotes_select" on report_upvotes
  for select to authenticated using (true);
create policy "upvotes_insert" on report_upvotes
  for insert to authenticated with check (user_id = auth.uid());
create policy "upvotes_delete" on report_upvotes
  for delete to authenticated using (user_id = auth.uid());

-- TASKS: petugas lihat/update miliknya; admin penuh;
-- warga boleh lihat task laporannya (untuk konfirmasi hasil).
create policy "tasks_select" on tasks
  for select to authenticated using (
    petugas_id = auth.uid()
    or current_role_of() = 'admin'
    or exists (
      select 1 from reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );
create policy "tasks_insert_admin" on tasks
  for insert to authenticated with check (current_role_of() = 'admin');
create policy "tasks_update" on tasks
  for update to authenticated using (
    petugas_id = auth.uid() or current_role_of() = 'admin'
  );

-- TASK PHOTOS: insert oleh petugas pemilik task; select pihak terkait.
create policy "task_photos_select" on task_photos
  for select to authenticated using (
    exists (
      select 1 from tasks t
      left join reports r on r.id = t.report_id
      where t.id = task_id
        and (t.petugas_id = auth.uid()
             or current_role_of() = 'admin'
             or r.user_id = auth.uid())
    )
  );
create policy "task_photos_insert" on task_photos
  for insert to authenticated with check (
    exists (
      select 1 from tasks t
      where t.id = task_id and t.petugas_id = auth.uid()
    )
  );

-- TASK TIMELINE: mirip foto.
create policy "task_timeline_select" on task_timeline
  for select to authenticated using (true);
create policy "task_timeline_insert" on task_timeline
  for insert to authenticated with check (
    current_role_of() = 'admin'
    or exists (
      select 1 from tasks t
      where t.id = task_id and t.petugas_id = auth.uid()
    )
  );

-- ESCALATIONS: petugas pemilik task insert; admin + petugas lihat/update.
create policy "escalations_select" on task_escalations
  for select to authenticated using (true);
create policy "escalations_insert" on task_escalations
  for insert to authenticated with check (
    exists (
      select 1 from tasks t
      where t.id = task_id and t.petugas_id = auth.uid()
    )
  );
create policy "escalations_update" on task_escalations
  for update to authenticated using (
    current_role_of() = 'admin'
    or exists (
      select 1 from tasks t
      where t.id = task_id and t.petugas_id = auth.uid()
    )
  );

-- REVIEWS: admin atau warga pelapor.
create policy "reviews_select" on task_reviews
  for select to authenticated using (true);
create policy "reviews_insert" on task_reviews
  for insert to authenticated with check (
    reviewer_id = auth.uid()
    and (
      current_role_of() = 'admin'
      or exists (
        select 1 from tasks t
        join reports r on r.id = t.report_id
        where t.id = task_id and r.user_id = auth.uid()
      )
    )
  );

-- NOTIFICATIONS: lihat/update milik sendiri; insert oleh user login
-- (MVP: klien menulis notifikasi; produksi sebaiknya via trigger/edge function).
create policy "notifications_select_own" on notifications
  for select to authenticated using (user_id = auth.uid());
create policy "notifications_update_own" on notifications
  for update to authenticated using (user_id = auth.uid());
create policy "notifications_insert" on notifications
  for insert to authenticated with check (true);

-- ============================================================
-- REALTIME (wajib agar .stream() Flutter tidak channelError)
-- ============================================================
-- Publication supabase_realtime dibuat kosong secara default di project
-- baru; tabel yang dipakai lewat `.stream()` di kode harus didaftarkan
-- manual di sini (atau lewat Dashboard > Database > Replication).
-- Dibungkus DO block + cek pg_publication_tables agar aman dijalankan ulang.
do $$
declare
  t text;
begin
  foreach t in array array['reports','report_timeline','tasks','task_timeline','notifications']
  loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table %I', t);
    end if;
  end loop;
end $$;

-- ============================================================
-- STORAGE BUCKETS (jalankan sekali)
-- ============================================================
insert into storage.buckets (id, name, public)
values ('report-photos', 'report-photos', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('task-photos', 'task-photos', true)
on conflict (id) do nothing;

create policy "storage_upload" on storage.objects
  for insert to authenticated
  with check (bucket_id in ('report-photos', 'task-photos'));
create policy "storage_read" on storage.objects
  for select to public
  using (bucket_id in ('report-photos', 'task-photos'));

-- ============================================================
-- SEED AKUN (opsional untuk pengujian)
-- ============================================================
-- 1. Buat user lewat Dashboard Supabase (Authentication > Add user):
--    - admin@laporinaja.app  / password bebas
--    - 0813xxxxx@warga.laporinaja.app (format email sintetis untuk login HP)
-- 2. Lalu ubah role-nya:
--    update profiles set role = 'admin',  dinas_name = 'Dinas PUPR Kota Bandung' where email = 'admin@laporinaja.app';
--    update profiles set role = 'petugas', dinas_name = 'CV Karya Terang' where phone = '0813xxxxx';
