// Commit 8 — Advanced Dart (04:18:36)
// Future, async/await: proses asinkron yang menghasilkan SATU nilai.
// Jalankan: dart lib/09_futures.dart

// Future<int> = janji bahwa sebuah int akan tersedia nanti.
// Di sini "perhitungan berat" disimulasikan dengan delay 3 detik.
Future<int> multipliedByTwo(int a) {
  return Future.delayed(
    const Duration(seconds: 3),
    () => a * 2,
  );
}

void main() async {
  // TANPA await: yang didapat objek Future-nya, bukan nilainya
  final withoutAwait = multipliedByTwo(10);
  print('tanpa await : $withoutAwait'); // Instance of 'Future<int>'

  // DENGAN await: tunggu hasilnya (fungsi wajib ditandai async)
  print('menunggu 3 detik...');
  final result = await multipliedByTwo(10);
  print('dengan await: $result'); // 20

  // await berantai — total ±6 detik karena berurutan
  final chained = await multipliedByTwo(await multipliedByTwo(5));
  print('berantai    : $chained'); // 20
}
