// Commit 6 — Sound Null Safety (02:46:44)
// null = ketiadaan nilai. Operator: ?  ??  ??=  ?.  !  + late.
// Jalankan: dart lib/05_null_safety.dart

// Nilai nullable "dari luar" (meniru data dari API/database). Karena datang dari
// fungsi, analyzer tidak bisa menebak isinya saat compile time — jadi demo
// operator null-aware di bawah tidak salah dianggap dead code.
String? maybeName(bool present) => present ? 'foo' : null;
List<String>? maybeNames(bool present) => present ? ['foo', 'bar', 'baz'] : null;

void main() {
  // Tipe nullable: tambahkan ? di belakang tipe
  String? name = maybeName(false); // saat ini null (nilai absen)
  print('awal: $name'); // null
  name = maybeName(true);
  print('setelah diisi: $name'); // foo

  // List nullable vs isi nullable — posisi ? menentukan makna
  List<String>? maybeList = maybeNames(false); // list-nya boleh null, isinya tidak
  List<String?> listOfMaybe = ['foo', null, 'baz']; // isinya boleh null
  print('$maybeList | $listOfMaybe');

  // ?? — ambil nilai non-null pertama (kiri ke kanan)
  final firstName = maybeName(false); // null
  final middleName = maybeName(true); // 'foo'
  final lastName = maybeName(true);
  final firstNonNull = firstName ?? middleName ?? lastName;
  print('non-null pertama: $firstNonNull'); // foo

  // ??= — isi HANYA jika saat ini null
  String? nickname = maybeName(false); // null
  nickname ??= 'anon'; // null → diisi jadi 'anon'
  // Catatan: kalau ??= dipanggil lagi setelah nickname terisi, ia akan diabaikan.
  print('nickname: $nickname'); // anon

  // ?. — akses kondisional; hasilnya ikut nullable
  final length = maybeList?.length; // int? → null karena list-nya null
  print('length via ?. : $length');

  // Pola paling umum: ?. digabung ??
  final safeLength = maybeList?.length ?? 0; // int, bukan int?
  print('length aman: $safeLength');

  // Type promotion: setelah dicek != null, di dalam blok Dart menganggapnya
  // non-null — akses .length tanpa perlu ?. maupun !
  if (maybeList != null) {
    print('panjang list: ${maybeList.length}');
  } else {
    print('maybeList memang null');
  }

  // ! — force unwrap. Crash kalau ternyata null. Pakai HANYA saat 100% yakin.
  final sure = maybeName(true);
  print(sure!.toUpperCase()); // FOO

  // late — janji: "ku isi nanti sebelum dipakai"
  late String motto;
  motto = 'belajar tiap hari'; // wajib terisi sebelum baris berikut
  print('motto: $motto');
}
