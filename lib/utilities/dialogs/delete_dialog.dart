// SNAPSHOT COMMIT 34 — Deleting Existing Notes (21:56:04)
// Salin ke: lib/utilities/dialogs/delete_dialog.dart
//
// Dialog konfirmasi hapus yang reusable. Mengembalikan Future<bool>:
// true = user menekan "Hapus", false = batal / tutup dialog.

import 'package:flutter/material.dart';

Future<bool> showDeleteDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Hapus'),
        content: const Text('Yakin mau menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  ).then((value) => value ?? false);
}
