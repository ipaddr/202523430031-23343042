// Commit 4 — Introduction to Dart (01:14:42)
// Function: deklarasi, return type, named parameter, default value, arrow syntax.
// Jalankan: dart lib/02_functions.dart

// Struktur: <tipeReturn> <namaCamelCase>(<parameter>) { ... }
String getFullName(String firstName, String lastName) {
  return '$firstName $lastName';
}

// Arrow syntax: untuk fungsi yang isinya satu ekspresi saja
int add(int a, int b) => a + b;

// Named parameter: wajib diisi kalau ditandai `required`,
// boleh punya default value kalau tidak required
void greet({required String name, String greeting = 'Halo'}) {
  print('$greeting, $name!');
}

// void = tidak mengembalikan apa-apa
void printMyName() {
  print('Labib Althaf');
}

void main() {
  // memanggil fungsi = calling / invoking; tempat pemanggilan = call site
  print(getFullName('Foo', 'Bar')); // Foo Bar
  print(add(2, 3)); // 5

  greet(name: 'Budi'); // pakai default greeting
  greet(name: 'Sari', greeting: 'Selamat pagi');

  printMyName();

  // Tanpa $, teks ditulis apa adanya — ini bug klasik pemula:
  const firstName = 'Foo';
  print('firstName lastName'); // salah: literal
  print('$firstName benar'); // benar: nilai variabel
}
