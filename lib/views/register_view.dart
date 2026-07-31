// SNAPSHOT COMMIT 15 — Separating App Initialization (09:53:10)
// Salin file ini ke: lib/views/register_view.dart
//
// Perubahan dari commit 14: FutureBuilder + Firebase.initializeApp DIHAPUS.
// View ini sekarang murni UI + logic register. Init ada di main.dart.
// Navigasi ke login tetap pakai Navigator.push(MaterialPageRoute(...)).

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_view.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final TextEditingController _email;
  late final TextEditingController _password;

  @override
  void initState() {
    _email = TextEditingController();
    _password = TextEditingController();
    super.initState();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Column(
        children: [
          TextField(
            controller: _email,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: 'Masukkan email kamu di sini',
            ),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'Masukkan password kamu di sini',
            ),
          ),
          TextButton(
            onPressed: () async {
              final email = _email.text;
              final password = _password.text;
              try {
                final userCredential = await FirebaseAuth.instance
                    .createUserWithEmailAndPassword(
                  email: email,
                  password: password,
                );
                print(userCredential);
              } on FirebaseAuthException catch (e) {
                if (e.code == 'weak-password') {
                  print('Password terlalu lemah');
                } else if (e.code == 'email-already-in-use') {
                  print('Email sudah terdaftar');
                } else if (e.code == 'invalid-email') {
                  print('Format email tidak valid');
                } else {
                  print('Terjadi kesalahan: ${e.code}');
                }
              }
            },
            child: const Text('Register'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const LoginView(),
                ),
              );
            },
            child: const Text('Sudah punya akun? Login di sini'),
          ),
        ],
      ),
    );
  }
}
