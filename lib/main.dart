// SNAPSHOT COMMIT 17 — Email Verification View (11:10:34)
// Salin ke: lib/main.dart
//
// Perubahan dari baseline: cabang "user ada tapi belum verifikasi" sekarang
// mengembalikan VerifyEmailView (bukan placeholder). Ingat: JANGAN push view di
// dalam builder FutureBuilder — cukup di-return sebagai konten.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:my_notes/firebase_options.dart';
import 'package:my_notes/views/login_view.dart';
import 'package:my_notes/views/verify_email_view.dart';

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
              return const Scaffold(
                body: Center(child: Text('Login sukses — email terverifikasi')),
              );
            }
            return const VerifyEmailView();
          default:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
        }
      },
    );
  }
}
