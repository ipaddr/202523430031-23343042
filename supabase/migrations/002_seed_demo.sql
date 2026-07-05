-- ============================================================
-- LaporinAja - SEED DATA untuk Supabase (opsional)
-- Menyalin data contoh mode demo ke backend Supabase asli:
-- 5 akun (2 warga, 2 petugas, 1 admin), 7 laporan + timeline,
-- 5 tugas, foto bukti, review, kendala, notifikasi, upvote.
--
-- CARA PAKAI:
-- 1. WAJIB buat dulu 5 user di Dashboard Supabase
--    (Authentication > Users > Add user, centang "Auto Confirm User"):
--      admin@demo.id      / demo123
--      petugas@demo.id    / demo123
--      petugas2@demo.id   / demo123
--      warga@demo.id      / demo123
--      warga2@demo.id     / demo123
-- 2. Jalankan seluruh file ini di SQL Editor.
-- 3. Login di app dengan mengetik EMAIL di atas + password demo123.
--
-- Aman dijalankan ulang: data seed dibersihkan dulu lewat ID tetap.
-- ============================================================

do $$
declare
  v_warga    uuid;
  v_warga2   uuid;
  v_petugas  uuid;
  v_petugas2 uuid;
  v_admin    uuid;

  -- ID tetap agar idempotent (cleanup + ON CONFLICT).
  r1 uuid := '11111111-1111-1111-1111-111111110001';
  r2 uuid := '11111111-1111-1111-1111-111111110002';
  r3 uuid := '11111111-1111-1111-1111-111111110003';
  r4 uuid := '11111111-1111-1111-1111-111111110004';
  r5 uuid := '11111111-1111-1111-1111-111111110005';
  r6 uuid := '11111111-1111-1111-1111-111111110006';
  r7 uuid := '11111111-1111-1111-1111-111111110007';
  t1 uuid := '22222222-2222-2222-2222-222222220001';
  t2 uuid := '22222222-2222-2222-2222-222222220002';
  t3 uuid := '22222222-2222-2222-2222-222222220003';
  t4 uuid := '22222222-2222-2222-2222-222222220004';
  t5 uuid := '22222222-2222-2222-2222-222222220005';
begin
  -- ── Resolve akun (harus sudah dibuat di Authentication) ──
  select id into v_warga    from profiles where email = 'warga@demo.id';
  select id into v_warga2   from profiles where email = 'warga2@demo.id';
  select id into v_petugas  from profiles where email = 'petugas@demo.id';
  select id into v_petugas2 from profiles where email = 'petugas2@demo.id';
  select id into v_admin    from profiles where email = 'admin@demo.id';

  if v_warga is null or v_warga2 is null or v_petugas is null
     or v_petugas2 is null or v_admin is null then
    raise exception 'Ada akun yang belum dibuat. Buat dulu 5 user di '
      'Authentication: admin@demo.id, petugas@demo.id, petugas2@demo.id, '
      'warga@demo.id, warga2@demo.id (semua password demo123).';
  end if;

  -- ── Perbaiki role + profil (INI yang membuat login admin/petugas benar) ──
  update profiles set name='Andi Saputra',  role='warga',
    phone='081234567890', reputation_score=86 where id=v_warga;
  update profiles set name='Siti Rahma',    role='warga',
    phone='081298765432', reputation_score=54 where id=v_warga2;
  update profiles set name='Budi Santoso',  role='petugas',
    phone='081311112222', dinas_name='CV Karya Terang - Dinas PUPR',
    task_completed_count=12, task_avg_duration_hours=9.5 where id=v_petugas;
  update profiles set name='Joko Pratama',  role='petugas',
    phone='081333334444', dinas_name='UPT Pertamanan - DPKP',
    task_completed_count=7,  task_avg_duration_hours=14.2 where id=v_petugas2;
  update profiles set name='Ratna Dewi',    role='admin',
    phone='081355556666', dinas_name='Dinas PUPR Kota Bandung' where id=v_admin;

  -- ── Bersihkan seed lama (cascade menghapus timeline/foto/review/notif) ──
  delete from tasks   where id in (t1,t2,t3,t4,t5);
  delete from reports where id in (r1,r2,r3,r4,r5,r6,r7);

  -- ── LAPORAN ──
  insert into reports (id,user_id,category,category_label,description,address,
    latitude,longitude,urgency,status,upvote_count,image_urls,assigned_dinas,
    assigned_petugas_id,created_at) values
   (r1,v_warga,'road','Jalan Rusak',
    'Jalan berlubang besar depan SDN 3. Lubang cukup dalam dan berbahaya untuk pengendara motor, terutama saat hujan.',
    'Jl. Kenanga No. 12, Sukamaju',-6.9105,107.6051,'high','new',24,
    array['https://upload.wikimedia.org/wikipedia/commons/3/39/Stra%C3%9Fensch%C3%A4den_viele_Schlagl%C3%B6cher%2C_katastrophaler_Asphaltbelag_%282024-08-11%29_05.jpg'],null,null,
    now()-interval '25 minutes'),
   (r2,v_warga,'lamp','Lampu Jalan',
    'Lampu PJU mati total di sepanjang Jl. Merdeka Raya dekat pasar, jalan sangat gelap dan rawan saat malam.',
    'Jl. Merdeka Raya, dekat pasar',-6.9182,107.6140,'medium','in_progress',18,
    array['https://upload.wikimedia.org/wikipedia/commons/thumb/3/3b/Shattered_light_fixture_3.jpg/960px-Shattered_light_fixture_3.jpg'],'Dinas Perhubungan',v_petugas,
    now()-interval '2 days'),
   (r3,v_warga,'trash','Sampah',
    'Sampah menumpuk di lahan kosong samping minimarket, mulai berbau dan mengundang lalat.',
    'Jl. Anggrek, samping minimarket',-6.9210,107.6015,'medium','pending_review',12,
    array['https://upload.wikimedia.org/wikipedia/commons/thumb/2/24/Garbage_pile_-_panoramio.jpg/960px-Garbage_pile_-_panoramio.jpg'],'Dinas Lingkungan Hidup',v_petugas,
    now()-interval '3 days'),
   (r4,v_warga,'drain','Drainase',
    'Drainase tersumbat di depan ruko Melati blok B, air meluap ke jalan setiap hujan deras.',
    'Ruko Melati, blok B',-6.9078,107.6172,'high','done',31,
    array['https://upload.wikimedia.org/wikipedia/commons/b/be/Saluran_Drainase_Di_Ambal_Kebumen.jpg'],'Dinas PUPR',v_petugas,
    now()-interval '6 days'),
   (r5,v_warga2,'park','Taman',
    'Pohon tumbang menutup trotoar di pintu barat Taman Cempaka, pejalan kaki harus turun ke jalan.',
    'Taman Cempaka, pintu barat',-6.9200,107.6205,'medium','assigned',9,
    array['https://upload.wikimedia.org/wikipedia/commons/thumb/5/55/Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg/960px-Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg'],'Dinas Perumahan & Pertamanan',v_petugas2,
    now()-interval '9 hours'),
   (r6,v_warga2,'drain','Drainase',
    'Drainase tersumbat sampah di Gg. Melati III, air meluap sampai ke halaman warga saat hujan.',
    'Gg. Melati III, RT 04/RW 02',-6.9139,107.5968,'high','verified',15,
    array['https://upload.wikimedia.org/wikipedia/commons/thumb/b/b1/Waste_in_rain_gutter_near_school_Bali.jpg/960px-Waste_in_rain_gutter_near_school_Bali.jpg'],'Dinas PUPR',null,
    now()-interval '6 hours'),
   (r7,v_warga2,'road','Jalan Rusak',
    'Aspal mengelupas cukup panjang di tanjakan Jl. Cemara, licin ketika hujan.',
    'Jl. Cemara, tanjakan RW 05',-6.9251,107.6089,'medium','blocked',7,
    array['https://upload.wikimedia.org/wikipedia/commons/0/00/Cracks_in_the_surface_-_geograph.org.uk_-_477638.jpg'],'Dinas PUPR',v_petugas,
    now()-interval '30 hours');

  -- ── TIMELINE LAPORAN ──
  insert into report_timeline (report_id,title,description,status,created_at) values
   (r1,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '25 minutes'),

   (r2,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '2 days'),
   (r2,'Diverifikasi dan diteruskan','Ke Dinas Perhubungan, bidang pju','verified',now()-interval '46 hours'),
   (r2,'Petugas ditugaskan','Tim CV Karya Terang menerima tugas','assigned',now()-interval '44 hours'),
   (r2,'Sedang dikerjakan','Progres 50%, penggantian armatur dan kabel','in_progress',now()-interval '3 hours'),

   (r3,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '3 days'),
   (r3,'Diverifikasi dan diteruskan','Ke Dinas Lingkungan Hidup, bidang kebersihan','verified',now()-interval '70 hours'),
   (r3,'Petugas ditugaskan','Tim CV Karya Terang menerima tugas','assigned',now()-interval '68 hours'),
   (r3,'Pengerjaan selesai, menunggu verifikasi','Foto sebelum-sesudah diunggah petugas','pending_review',now()-interval '8 hours'),

   (r4,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '6 days'),
   (r4,'Diverifikasi dan diteruskan','Ke Dinas PUPR, bidang sumber daya air','verified',now()-interval '140 hours'),
   (r4,'Selesai dan terkonfirmasi','Disetujui dinas dan dikonfirmasi pelapor','done',now()-interval '4 days'),

   (r5,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '9 hours'),
   (r5,'Diverifikasi dan diteruskan','Ke Dinas Perumahan & Pertamanan, bidang pertamanan','verified',now()-interval '8 hours'),
   (r5,'Petugas ditugaskan','UPT Pertamanan menerima tugas','assigned',now()-interval '7 hours'),

   (r6,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '6 hours'),
   (r6,'Diverifikasi dan diteruskan','Ke Dinas PUPR, bidang sumber daya air','verified',now()-interval '5 hours'),

   (r7,'Laporan diterima','Masuk ke sistem dan mendapat nomor laporan','new',now()-interval '30 hours'),
   (r7,'Diverifikasi dan diteruskan','Ke Dinas PUPR, bidang bina marga','verified',now()-interval '28 hours'),
   (r7,'Petugas melaporkan kendala','Cuaca buruk, pengerjaan ditunda sementara','blocked',now()-interval '5 hours');

  -- ── TUGAS ──
  insert into tasks (id,report_id,petugas_id,assigned_by,status,progress_percent,
    sla_deadline,started_at,completed_at,created_at) values
   (t1,r2,v_petugas, v_admin,'in_progress', 50,(now()-interval '44 hours')+interval '72 hours',now()-interval '6 hours',null,               now()-interval '44 hours'),
   (t2,r3,v_petugas, v_admin,'pending_review',100,(now()-interval '68 hours')+interval '72 hours',now()-interval '24 hours',now()-interval '8 hours',now()-interval '68 hours'),
   (t3,r4,v_petugas, v_admin,'done',        100,(now()-interval '138 hours')+interval '24 hours',now()-interval '120 hours',now()-interval '102 hours',now()-interval '138 hours'),
   (t4,r5,v_petugas2,v_admin,'assigned',      0,(now()-interval '7 hours')+interval '72 hours',null,null,                              now()-interval '7 hours'),
   (t5,r7,v_petugas, v_admin,'blocked',      25,(now()-interval '28 hours')+interval '72 hours',now()-interval '9 hours',null,           now()-interval '28 hours');

  -- ── TIMELINE TUGAS ──
  insert into task_timeline (task_id,title,description,status,created_at) values
   (t1,'Tugas diterima','Ditugaskan oleh Ratna Dewi','assigned',now()-interval '44 hours'),
   (t1,'Progres 50%','Penggantian armatur dan penarikan kabel baru','in_progress',now()-interval '3 hours'),
   (t2,'Tugas diterima','Ditugaskan oleh Ratna Dewi','assigned',now()-interval '68 hours'),
   (t2,'Pengerjaan selesai','Menunggu verifikasi admin dan konfirmasi warga','pending_review',now()-interval '8 hours'),
   (t3,'Tugas diterima','Ditugaskan oleh Ratna Dewi','assigned',now()-interval '138 hours'),
   (t3,'Selesai terkonfirmasi','Disetujui admin dan dikonfirmasi warga','done',now()-interval '96 hours'),
   (t4,'Tugas diterima','Ditugaskan oleh Ratna Dewi','assigned',now()-interval '7 hours'),
   (t5,'Tugas diterima','Ditugaskan oleh Ratna Dewi','assigned',now()-interval '28 hours'),
   (t5,'Kendala diajukan','Cuaca buruk, menunggu hujan reda','blocked',now()-interval '5 hours');

  -- ── FOTO BUKTI (tugas t2) ──
  insert into task_photos (task_id,type,image_url,gps_latitude,gps_longitude,
    gps_verified,distance_meters,created_at) values
   (t2,'before','https://upload.wikimedia.org/wikipedia/commons/thumb/6/62/Pile_of_garbage_2.jpg/960px-Pile_of_garbage_2.jpg',-6.9209,107.6014,true,16,now()-interval '24 hours'),
   (t2,'after', 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/95/Cleaning_the_pavements_%282309763845%29.jpg/960px-Cleaning_the_pavements_%282309763845%29.jpg', -6.9209,107.6015,true,12,now()-interval '8 hours');

  -- ── REVIEW (tugas t3 selesai) ──
  insert into task_reviews (task_id,reviewer_id,reviewer_role,decision,notes,created_at) values
   (t3,v_admin,'admin','approved','Hasil sesuai standar, saluran sudah lancar.',now()-interval '99 hours'),
   (t3,v_warga,'warga','approved','Air sudah tidak meluap lagi. Terima kasih!',now()-interval '96 hours');

  -- ── KENDALA (tugas t5) ──
  insert into task_escalations (task_id,type,description,status,created_at) values
   (t5,'weather','Hujan deras sejak siang, pengaspalan tidak bisa dilakukan hari ini.','open',now()-interval '5 hours');

  -- ── UPVOTE milik Andi ──
  insert into report_upvotes (report_id,user_id) values
   (r5,v_warga),(r6,v_warga) on conflict do nothing;

  -- ── NOTIFIKASI ──
  insert into notifications (user_id,title,body,type,report_id,task_id,created_at) values
   (v_warga,'Laporanmu mulai dikerjakan','Lampu PJU mati total - petugas CV Karya Terang mulai bekerja di lokasi.','task_progress',r2,null,now()-interval '3 hours'),
   (v_warga,'Menunggu konfirmasimu','Perbaikan "Sampah menumpuk di lahan kosong" dilaporkan selesai.','needs_confirmation',r3,null,now()-interval '8 hours'),
   (v_warga,'12 warga mendukung laporanmu','Sampah menumpuk di lahan kosong naik prioritas berkat dukungan warga.','upvote',r3,null,now()-interval '26 hours'),
   (v_petugas,'Tugas baru untukmu','Perbaikan lampu PJU Jl. Merdeka Raya, target selesai 24 jam.','task_assigned',null,t1,now()-interval '44 hours'),
   (v_admin,'Butuh verifikasi hasil kerja','Tugas kebersihan Jl. Anggrek selesai dikerjakan, cek foto bukti.','review',null,t2,now()-interval '8 hours'),
   (v_admin,'Petugas melaporkan kendala','Pengaspalan Jl. Cemara tertunda karena cuaca buruk.','escalation',null,t5,now()-interval '5 hours');

  -- ── Set statistik profil (deterministik, sesudah insert) ──
  update profiles set report_count=4 where id=v_warga;
  update profiles set report_count=3 where id=v_warga2;

  raise notice 'Seed LaporinAja selesai: 7 laporan, 5 tugas, notifikasi & role diperbaiki.';
end $$;
