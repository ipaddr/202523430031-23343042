// SNAPSHOT COMMIT 22 — Error Handling in Login View (13:51:17)
// Salin ke: lib/utilities/show_error_dialog.dart
//
// Helper reusable untuk menampilkan pesan error ke user lewat AlertDialog.
// Dipakai login view (commit 22) lalu register view (commit 23).

import 'package:flutter/material.dart';

Future<void> showErrorDialog(
  BuildContext context,
  String text,
) {
  return showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Terjadi kesalahan'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}
