// Commit 8 — Advanced Dart (04:18:36)
// Stream: pipa data yang terus mengalir (Future yang "tidak selesai-selesai").
// Konsumsi dengan `await for`. Generator: sync* / async* + yield.
// Jalankan: dart lib/10_streams.dart

// Stream berisi satu nilai — mirip Future, tapi lewat pipa
Stream<String> getName() {
  return Stream.value('foo');
}

// Stream periodik: keluarkan nilai baru tiap detik (contoh nyata: jam di layar)
Stream<String> tickingName() {
  return Stream.periodic(
    const Duration(seconds: 1),
    (tick) => 'foo #$tick',
  );
}

// Generator sinkron: menghasilkan Iterable secara lazy dengan yield
Iterable<int> getOneTwoThree() sync* {
  yield 1;
  yield 2;
  yield 3; // tidak pernah dihitung kalau konsumen break sebelum sampai sini
}

void main() async {
  // await for = tunggu nilai-nilai di dalam stream, satu per satu
  await for (final value in getName()) {
    print('dari getName: $value');
  }
  print('stream getName selesai');

  // Stream periodik tidak pernah selesai sendiri → batasi dengan take(3)
  await for (final value in tickingName().take(3)) {
    print('tick: $value');
  }
  print('stream periodik dihentikan setelah 3 nilai');

  // Generator + lazy: break membuat yield 3 tidak pernah dieksekusi
  for (final value in getOneTwoThree()) {
    print('generator: $value');
    if (value == 2) break;
  }
}
