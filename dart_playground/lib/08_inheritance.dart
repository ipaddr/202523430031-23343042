// Commit 7 — Enumerations, Classes and Objects (03:27:12)
// Inheritance (extends), override, abstract class, implements, mixin (with).
// Jalankan: dart lib/08_inheritance.dart

// Abstract class: tidak bisa di-instantiate langsung —
// kumpulan kemampuan untuk diwarisi class lain.
abstract class LivingThing {
  void breathe() => print('Makhluk hidup bernapas');
  void move() => print('Aku bergerak');
}

// extends = mewarisi semua fungsi LivingThing (DRY: jangan mengulang kode)
class Cat extends LivingThing {
  @override
  void move() {
    super.move(); // tetap panggil versi induk
    print('...dengan mengendap-endap');
  }
}

// Kontrak murni untuk implements
abstract class CanFly {
  void fly();
}

// implements = wajib menulis ulang SEMUA anggota kontrak
class Bird extends LivingThing implements CanFly {
  @override
  void fly() => print('Burung terbang tinggi');
}

// mixin = kemampuan tambahan yang bisa ditempel ke class mana pun
mixin Meowing {
  void meow() => print('Meong!');
}

class HouseCat extends Cat with Meowing {}

void main() {
  // final thing = LivingThing(); // ERROR: abstract class tak bisa dibuat

  final fluffers = Cat();
  fluffers.breathe(); // warisan dari LivingThing
  fluffers.move(); // versi override

  final bird = Bird();
  bird.breathe();
  bird.fly();

  final houseCat = HouseCat();
  houseCat.meow(); // dari mixin
  houseCat.breathe(); // dari rantai warisan
}
