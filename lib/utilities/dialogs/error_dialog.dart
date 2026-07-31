// SNAPSHOT COMMIT 43 — Moving to Bloc for Routing and Dialogs (28:52:45)
// Salin ke: lib/utilities/dialogs/error_dialog.dart
//
// Menggantikan lib/utilities/show_error_dialog.dart (yang di-`git rm`).
// Nama fungsinya tetap showErrorDialog supaya pemakaian di view nyaris tak
// berubah — cukup ganti import-nya.

import 'package:flutter/material.dart';
import 'package:my_notes/utilities/dialogs/generic_dialog.dart';

Future<void> showErrorDialog(
  BuildContext context,
  String text,
) {
  return showGenericDialog<void>(
    context: context,
    title: 'Terjadi kesalahan',
    content: text,
    optionsBuilder: () => {
      'OK': null,
    },
  );
}
