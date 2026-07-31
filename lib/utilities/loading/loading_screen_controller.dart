// SNAPSHOT COMMIT 44 — Loading Screens (28:58:23)
// Salin ke: lib/utilities/loading/loading_screen_controller.dart
//
// "Remote control" untuk overlay loading: satu fungsi untuk menutup, satu untuk
// mengubah teksnya. LoadingScreen menyimpan controller ini saat overlay aktif.

import 'package:flutter/foundation.dart' show immutable;

typedef CloseLoadingScreen = bool Function();
typedef UpdateLoadingScreen = bool Function(String text);

@immutable
class LoadingScreenController {
  final CloseLoadingScreen close;
  final UpdateLoadingScreen update;

  const LoadingScreenController({
    required this.close,
    required this.update,
  });
}
