// SNAPSHOT COMMIT 35 — Updating Existing Notes (22:40:46)
// Salin ke: lib/extensions/buildcontext/get_arguments.dart
//
// Extension untuk membaca argument route apa pun secara rapi & type-safe,
// tanpa boilerplate ModalRoute berulang. Dipakai CreateUpdateNoteView untuk
// menerima DatabaseNote yang mau diedit.

import 'package:flutter/material.dart' show BuildContext, ModalRoute;

extension GetArgument on BuildContext {
  T? getArgument<T>() {
    final modalRoute = ModalRoute.of(this);
    if (modalRoute != null) {
      final args = modalRoute.settings.arguments;
      if (args != null && args is T) {
        return args as T;
      }
    }
    return null;
  }
}
