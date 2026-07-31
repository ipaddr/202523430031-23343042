// Commit 8 — Advanced Dart (04:18:36)
// Extension: menambah kemampuan ke class yang sudah ada tanpa mengubahnya.
// Jalankan: dart lib/12_extensions.dart

class Cat {
  final String name;
  const Cat(this.name);
}

class Person {
  final String firstName;
  final String lastName;
  const Person(this.firstName, this.lastName);
}

// Extension berisi method
extension Run on Cat {
  void run() => print('Kucing $name sedang berlari');
}

// Extension berisi getter (properti read-only)
extension FullName on Person {
  String get fullName => '$firstName $lastName';
}

// Extension pada tipe bawaan pun bisa
extension Doubled on int {
  int get doubled => this * 2;
}

void main() {
  const meow = Cat('Fluffers');
  meow.run(); // method "baru" tanpa menyentuh class Cat

  const foo = Person('Foo', 'Bar');
  print('Nama lengkap: ${foo.fullName}');

  print('21.doubled = ${21.doubled}');
}
