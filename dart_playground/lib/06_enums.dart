// Commit 7 — Enumerations, Classes and Objects (03:27:12)
// enum, switch, .name, enhanced enum dengan method.
// Jalankan: dart lib/06_enums.dart

enum AnimalType { bunny, cat, dog }

// Enhanced enum (Dart 2.17+): boleh punya field & method
enum PersonProperties {
  firstName('Nama depan'),
  lastName('Nama belakang'),
  age('Umur');

  final String label;
  const PersonProperties(this.label);

  String describe() => '$name → $label';
}

void test(AnimalType animalType) {
  // switch = cara yang direkomendasikan untuk branching enum.
  // Setiap case wajib break/return, kalau tidak: compile error.
  switch (animalType) {
    case AnimalType.bunny:
      print('Suara kelinci');
      break;
    case AnimalType.cat:
      print('Aku suka kucing');
      break;
    case AnimalType.dog:
      print('Anjingnya fluffy');
      break;
  }
  print('fungsi test selesai'); // tercapai karena pakai break, bukan return
}

void main() {
  print(AnimalType.cat); // AnimalType.cat (representasi lengkap)
  print(AnimalType.cat.name); // cat (string-nya saja)

  test(AnimalType.cat);

  for (final prop in PersonProperties.values) {
    print(prop.describe());
  }
}
