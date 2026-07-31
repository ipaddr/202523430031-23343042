// SNAPSHOT COMMIT 26 — Migrating to our Auth Service (15:55:22)
// Salin ke: lib/main.dart
//
// Perubahan: tidak ada lagi import firebase_auth / firebase_core / firebase_options
// di main. Inisialisasi & cek user lewat AuthService.firebase().
//   Firebase.initializeApp(...) -> AuthService.firebase().initialize()
//   FirebaseAuth.instance.currentUser -> AuthService.firebase().currentUser
//   user.emailVerified -> user.isEmailVerified

import 'package:flutter/material.dart';
import 'package:my_notes/constants/routes.dart';
import 'package:my_notes/services/auth/auth_service.dart';
import 'package:my_notes/views/login_view.dart';
import 'package:my_notes/views/notes/notes_view.dart';
import 'package:my_notes/views/register_view.dart';
import 'package:my_notes/views/verify_email_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      title: 'My Notes',
      home: const HomePage(),
      routes: {
        loginRoute: (context) => const LoginView(),
        registerRoute: (context) => const RegisterView(),
        notesRoute: (context) => const NotesView(),
        verifyEmailRoute: (context) => const VerifyEmailView(),
      },
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: AuthService.firebase().initialize(),
      builder: (context, snapshot) {
        switch (snapshot.connectionState) {
          case ConnectionState.done:
            final user = AuthService.firebase().currentUser;
            if (user == null) {
              return const LoginView();
            }
            if (user.isEmailVerified) {
              return const NotesView();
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
