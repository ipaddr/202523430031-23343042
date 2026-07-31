// SNAPSHOT COMMIT 43 — Moving to Bloc for Routing and Dialogs (28:52:45)
// Salin ke: lib/utilities/dialogs/generic_dialog.dart
//
// Satu fungsi dialog generik yang jadi fondasi semua dialog (error, logout,
// hapus, dsb). optionsBuilder memetakan teks tombol -> nilai yang dikembalikan
// saat tombol itu ditekan (null = dialog ditutup tanpa nilai).

import 'package:flutter/material.dart';

typedef DialogOptionBuilder<T> = Map<String, T?> Function();

Future<T?> showGenericDialog<T>({
  required BuildContext context,
  required String title,
  required String content,
  required DialogOptionBuilder<T> optionsBuilder,
}) {
  final options = optionsBuilder();
  return showDialog<T>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: options.keys.map((optionTitle) {
          final value = options[optionTitle];
          return TextButton(
            onPressed: () {
              if (value != null) {
                Navigator.of(context).pop(value);
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Text(optionTitle),
          );
        }).toList(),
      );
    },
  );
}
