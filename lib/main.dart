// SNAPSHOT COMMIT 15 — Separating App Initialization (09:53:10)
// Salin file ini ke: lib/main.dart
//
// Refactor: Firebase HANYA diinisialisasi satu kali di sini (di HomePage).
// HomePage mengecek auth state lalu menampilkan view yang sesuai.
// LoginView & RegisterView jadi murni UI + logic auth (tanpa init).
//
// Catatan: cabang emailVerified di bawah masih pakai placeholder Scaffold —
// VerifyEmailView & NotesView baru dibuat di Week 2/Week 3.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'views/login_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      title: 'My Notes',
      home: HomePage(),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      // SATU-SATUNYA titik inisialisasi Firebase di seluruh aplikasi
      future: Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ),
      builder: (context, snapshot) {
        switch (snapshot.connectionState) {
          case ConnectionState.done:
            final user = FirebaseAuth.instance.currentUser;
            if (user == null) {
              return const LoginView();
            }
            if (user.emailVerified) {
              // NotesView menyusul di chapter berikutnya
              return const Scaffold(
                body: Center(child: Text('Login sukses — email terverifikasi')),
              );
            }
            return const Scaffold(
              body: Center(child: Text('Verifikasi email kamu dulu ya')),
            );
          default:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
        }
      },
    );
  }
}
