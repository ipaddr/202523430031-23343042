// Commit 4 — Introduction to Dart (01:14:42)
// Variabel, tipe data, final vs const, string interpolation.
// Jalankan: dart lib/01_basics.dart

void main() {
  // var: tipe di-infer otomatis, nilai boleh diganti kapan pun
  var name = 'Alex';
  name = 'Anthony';

  // final: sekali diisi tidak bisa diganti lagi (dikunci saat runtime)
  final city = 'Jakarta';

  // const: nilai harus sudah pasti saat compile time
  const age = 27;
  // operasi antar-const tetap const
  const twiceTheAge = age * 2;

  // Tipe eksplisit (boleh, tapi biasanya cukup var/final karena Dart infer sendiri)
  String greeting = 'Halo';
  int year = 2025;
  double pi = 3.14;
  bool isStudent = true;

  // String interpolation: $namaVariabel atau ${ekspresi}
  print('$greeting, $name dari $city!');
  print('Umur $age, dua kalinya ${age * 2} (alias $twiceTheAge)');
  print('Tahun $year | pi = $pi | mahasiswa: $isStudent');

  // Baris ini sengaja dikomentari — final tidak boleh di-assign ulang:
  // city = 'Bandung'; // ERROR: can't be assigned
}
