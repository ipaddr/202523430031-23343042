// Commit 8 — Advanced Dart (04:18:36)
// Generics: satu class/fungsi untuk banyak tipe — hindari duplikasi.
// Jalankan: dart lib/11_generics.dart

// Tanpa generics kita butuh PairOfStrings, PairOfInts, dst.
// Dengan generics cukup satu class: A dan B diisi saat dipakai.
class Pair<A, B> {
  final A value1;
  final B value2;
  const Pair(this.value1, this.value2);

  @override
  String toString() => 'Pair<$A, $B>($value1, $value2)';
}

// Generic function: kembalikan elemen pertama, apa pun tipe list-nya
T? firstOrNull<T>(List<T> items) {
  if (items.isEmpty) return null;
  return items.first;
}

void main() {
  // Dart meng-infer tipenya sendiri dari argumen
  final names = Pair('foo', 'bar'); // Pair<String, String>
  final mixed = Pair('foo', 20); // Pair<String, int>
  print(names);
  print(mixed);

  print(firstOrNull([1, 2, 3])); // 1  (T = int)
  print(firstOrNull(<String>[])); // null (list kosong)
}
