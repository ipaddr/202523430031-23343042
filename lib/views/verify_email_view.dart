// SNAPSHOT COMMIT 41 — Converting our Auth Process to Bloc (26:24:31)
// Salin ke: lib/views/verify_email_view.dart
//
// Kirim email verifikasi -> AuthEventSendEmailVerification.
// "Kembali/ganti akun" -> AuthEventLogOut.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_notes/services/auth/bloc/auth_bloc.dart';
import 'package:my_notes/services/auth/bloc/auth_event.dart';

class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Email')),
      body: Column(
        children: [
          const Text('Kami sudah mengirim email verifikasi ke alamatmu.'),
          const Text('Silakan buka email itu untuk memverifikasi akun.'),
          const Text('Belum menerima email? Tekan tombol di bawah.'),
          TextButton(
            onPressed: () {
              context.read<AuthBloc>().add(
                    const AuthEventSendEmailVerification(),
                  );
            },
            child: const Text('Kirim email verifikasi'),
          ),
          TextButton(
            onPressed: () {
              context.read<AuthBloc>().add(
                    const AuthEventLogOut(),
                  );
            },
            child: const Text('Kembali / ganti akun'),
          ),
        ],
      ),
    );
  }
}
