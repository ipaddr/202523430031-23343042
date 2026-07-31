// SNAPSHOT COMMIT 45 — Final Touches Before App Release (29:48:31)
// Salin ke: lib/utilities/dialogs/password_reset_sent_dialog.dart
//
// Dialog konfirmasi bahwa link reset password sudah dikirim.

import 'package:flutter/material.dart';
import 'package:my_notes/utilities/dialogs/generic_dialog.dart';

Future<void> showPasswordResetSentDialog(BuildContext context) {
  return showGenericDialog<void>(
    context: context,
    title: 'Reset password',
    content:
        'Kami sudah mengirim link reset password. Silakan cek email kamu.',
    optionsBuilder: () => {
      'OK': null,
    },
  );
}
