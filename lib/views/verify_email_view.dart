// SNAPSHOT COMMIT 26 — Migrating to our Auth Service (15:55:22)
// Salin ke: lib/views/verify_email_view.dart
//
// Perubahan:
//   - Hapus import firebase_auth.
//   - currentUser?.sendEmailVerification() -> AuthService.firebase().sendEmailVerification()

import 'package:flutter/material.dart';
import 'package:my_notes/services/auth/auth_service.dart';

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
            onPressed: () async {
              await AuthService.firebase().sendEmailVerification();
            },
            child: const Text('Kirim email verifikasi'),
          ),
        ],
      ),
    );
  }
}
