-- ============================================================
-- LaporinAja - ganti gambar seed picsum (acak) dengan foto asli
-- yang sesuai konteks tiap laporan (Wikimedia Commons, bebas pakai).
-- Jalankan di SQL Editor Supabase (sekali; aman diulang).
--
-- Catatan: hanya memperbarui baris seed dari 002_seed_demo.sql
-- (ID tetap 1111...000N / 2222...000N). Laporan buatan manual
-- lewat aplikasi tidak tersentuh.
-- ============================================================

-- r1: jalan berlubang depan SDN 3 -> foto aspal penuh lubang
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/3/39/Stra%C3%9Fensch%C3%A4den_viele_Schlagl%C3%B6cher%2C_katastrophaler_Asphaltbelag_%282024-08-11%29_05.jpg'
] where id = '11111111-1111-1111-1111-111111110001';

-- r2: lampu PJU mati -> foto armatur lampu pecah
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/thumb/3/3b/Shattered_light_fixture_3.jpg/960px-Shattered_light_fixture_3.jpg'
] where id = '11111111-1111-1111-1111-111111110002';

-- r3: sampah menumpuk di lahan kosong -> foto tumpukan sampah
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/thumb/2/24/Garbage_pile_-_panoramio.jpg/960px-Garbage_pile_-_panoramio.jpg'
] where id = '11111111-1111-1111-1111-111111110003';

-- r4: drainase tersumbat ruko Melati -> foto saluran drainase (Kebumen)
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/b/be/Saluran_Drainase_Di_Ambal_Kebumen.jpg'
] where id = '11111111-1111-1111-1111-111111110004';

-- r5: pohon tumbang menutup trotoar -> foto dahan besar menutup trotoar
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/thumb/5/55/Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg/960px-Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg'
] where id = '11111111-1111-1111-1111-111111110005';

-- r6: drainase tersumbat sampah Gg. Melati -> foto selokan penuh sampah (Bali)
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b1/Waste_in_rain_gutter_near_school_Bali.jpg/960px-Waste_in_rain_gutter_near_school_Bali.jpg'
] where id = '11111111-1111-1111-1111-111111110006';

-- r7: aspal mengelupas tanjakan Jl. Cemara -> foto permukaan aspal retak
update reports set image_urls = array[
  'https://upload.wikimedia.org/wikipedia/commons/0/00/Cracks_in_the_surface_-_geograph.org.uk_-_477638.jpg'
] where id = '11111111-1111-1111-1111-111111110007';

-- Foto bukti tugas t2 (kebersihan Jl. Anggrek):
-- sebelum = tumpukan sampah, sesudah = trotoar sedang dibersihkan
update task_photos set image_url =
  'https://upload.wikimedia.org/wikipedia/commons/thumb/6/62/Pile_of_garbage_2.jpg/960px-Pile_of_garbage_2.jpg'
  where task_id = '22222222-2222-2222-2222-222222220002' and type = 'before';

update task_photos set image_url =
  'https://upload.wikimedia.org/wikipedia/commons/thumb/9/95/Cleaning_the_pavements_%282309763845%29.jpg/960px-Cleaning_the_pavements_%282309763845%29.jpg'
  where task_id = '22222222-2222-2222-2222-222222220002' and type = 'after';
