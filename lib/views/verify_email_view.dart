// SNAPSHOT COMMIT 17 — Email Verification View (11:10:34)
// Salin ke: lib/views/verify_email_view.dart
//
// Layar untuk user yang sudah login tapi email belum terverifikasi.
// Tombol mengirim ulang email verifikasi via currentUser.sendEmailVerification.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
              final user = FirebaseAuth.instance.currentUser;
              await user?.sendEmailVerification();
            },
            child: const Text('Kirim email verifikasi'),
          ),
        ],
      ),
    );
  }
}
