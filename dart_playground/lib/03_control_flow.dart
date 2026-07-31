// Commit 5 — Control Statements and Collections (02:01:26)
// if/else, operator, loop, ternary.
// Jalankan: dart lib/03_control_flow.dart

void main() {
  const name = 'foo';

  // if / else if / else — berhenti di branch pertama yang cocok
  if (name == 'foo') {
    print('Ya, ini foo');
  } else if (name != 'bar') {
    // branch ini benar juga, tapi TIDAK dieksekusi karena branch atas sudah kena
    print('Ini bukan bar');
  } else {
    print("Aku tidak tahu ini apa"); // double quote karena ada apostrof di kalimat asli
  }

  // Operator infix (dua operand, kiri & kanan)
  const age = 20;
  final halfOfAge = age / 2; // 10.0 (pembagian selalu double)
  final doubleTheAge = age * 2; // 40
  print('setengah: $halfOfAge, dua kali: $doubleTheAge');

  // Operator prefix (sebelum operand)
  var counter = age;
  --counter; // kurangi 1 lalu kembalikan → 19
  print('counter: $counter');

  // Fitur unik Dart: string dikali angka
  print('foo' * 3); // foofoofoo — pengganti lorem ipsum untuk teks dummy

  // for klasik + continue
  for (var i = 0; i < 3; i++) {
    if (i == 1) continue; // lewati iterasi ini
    print('for ke-$i');
  }

  // for-in + break
  final names = ['Foo', 'Bar', 'Baz'];
  for (final n in names) {
    if (n == 'Baz') break; // hentikan loop sepenuhnya
    print(n);
  }

  // while & do-while
  var j = 0;
  while (j < 2) {
    print('while ke-$j');
    j++;
  }
  var k = 0;
  do {
    print('do-while ke-$k'); // dieksekusi minimal sekali
    k++;
  } while (k < 1);

  // Ternary
  const score = 80;
  print(score >= 75 ? 'Lulus' : 'Remedial');
}
