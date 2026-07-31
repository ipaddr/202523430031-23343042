// Commit 5 — Control Statements and Collections (02:01:26)
// List, Set, Map, spread operator, collection-if.
// Jalankan: dart lib/04_collections.dart

void main() {
  // ===== List: berurutan, zero-based index =====
  final names = ['Foo', 'Bar', 'Baz'];
  print(names[0]); // Foo  (index pertama = 0, bukan 1!)
  print(names[2]); // Baz  (item ke-3 ada di index 2)
  // print(names[3]); // RangeError — index 3 tidak ada (hanya 0..2)

  print('jumlah: ${names.length}');
  names.add('Labib'); // mutasi boleh karena list-nya final tapi isinya tidak const
  print('setelah add: ${names.length} → $names');

  // .map dan .where — transformasi & filter
  final upper = names.map((n) => n.toUpperCase()).toList();
  final threeLetters = names.where((n) => n.length == 3).toList();
  print('upper: $upper');
  print('3 huruf: $threeLetters');

  // ===== Set: nilai unik, sintaks {} =====
  var uniqueNames = {'Foo', 'Bar'};
  uniqueNames.add('Foo'); // duplikat → diabaikan diam-diam
  uniqueNames.add('Baz');
  print('set: $uniqueNames'); // tetap 3 item

  // ===== Map: key-value, key harus unik =====
  var person = {'age': 20, 'name': 'Foo'};
  person['name'] = 'Bar'; // ubah nilai key yang ada
  person['lastName'] = 'Baz'; // key baru → ditambahkan
  print('map: $person');

  // ===== Common denominator: campuran tipe → Object =====
  const things = {'foo', 1}; // Set<Object> — "sekantong permen campur"
  print('things: $things (runtimeType: ${things.runtimeType})');

  // ===== Spread & collection-if =====
  const isAdmin = true;
  final base = ['home', 'profile'];
  final menu = [
    ...base, // spread: tumpahkan isi list lain
    if (isAdmin) 'admin-panel', // collection-if: elemen kondisional
  ];
  print('menu: $menu');
}
