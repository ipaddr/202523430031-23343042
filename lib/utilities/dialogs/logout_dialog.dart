// SNAPSHOT COMMIT 43 — Moving to Bloc for Routing and Dialogs (28:52:45)
// Salin ke: lib/utilities/dialogs/logout_dialog.dart
//
// Dialog konfirmasi logout, dibangun di atas showGenericDialog.

import 'package:flutter/material.dart';
import 'package:my_notes/utilities/dialogs/generic_dialog.dart';

Future<bool> showLogOutDialog(BuildContext context) {
  return showGenericDialog<bool>(
    context: context,
    title: 'Log out',
    content: 'Yakin mau logout dari aplikasi?',
    optionsBuilder: () => {
      'Batal': false,
      'Log out': true,
    },
  ).then((value) => value ?? false);
}
