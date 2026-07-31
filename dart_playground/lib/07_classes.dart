// Commit 7 — Enumerations, Classes and Objects (03:27:12)
// Class, constructor, named/factory constructor, getter/setter, static,
// operator == + hashCode, toString.
// Jalankan: dart lib/07_classes.dart

class Person {
  // instance field
  final String name;
  int _age; // "private" (underscore) → hanya diakses lewat getter/setter

  // constructor biasa
  Person(this.name, this._age);

  // named constructor — instansiasi dari bentuk data lain (mis. hasil parsing)
  Person.fromMap(Map<String, Object> map)
      : name = map['name'] as String,
        _age = map['age'] as int;

  // getter & setter
  int get age => _age;
  set age(int value) {
    if (value >= 0) _age = value;
  }

  // static: milik class, bukan instance
  static const String species = 'Homo sapiens';

  // instance method — hindari `this.` kalau tidak perlu (konvensi Dart)
  void introduce() => print('Halo, aku $name, umur $_age');

  @override
  String toString() => 'Person(name: $name, age: $_age)';
}

class Cat {
  final String name;
  const Cat(this.name);

  // factory constructor: "pabrik" instance dengan preset/logika khusus
  factory Cat.fluffBall() => const Cat('Fluff Ball');

  // custom operator ==: dua Cat dianggap sama kalau namanya sama.
  // covariant: parameter pasti Cat, bukan Object seperti definisi di superclass.
  @override
  bool operator ==(covariant Cat other) => other.name == name;

  // wajib menemani == supaya Set/Map bisa menghitung keunikan
  @override
  int get hashCode => name.hashCode;
}

void main() {
  // instantiation: membuat objek (instance) dari class
  final person = Person('Foo', 20);
  person.introduce();

  person.age = 21; // lewat setter
  print('umur baru: ${person.age}'); // lewat getter
  print(person); // otomatis memanggil toString()
  print('spesies (static): ${Person.species}');

  final fromMap = Person.fromMap({'name': 'Bar', 'age': 30});
  fromMap.introduce();

  final cat1 = Cat('foo');
  final cat2 = Cat('foo');
  print(cat1 == cat2 ? 'kucing sama' : 'kucing beda'); // sama, berkat operator ==

  final fluff = Cat.fluffBall();
  print('nama kucing pabrik: ${fluff.name}');
}
