// SNAPSHOT COMMIT 15 — Separating App Initialization (09:53:10)
// Salin file ini ke: lib/views/login_view.dart
//
// Perubahan dari commit 14: FutureBuilder + Firebase.initializeApp DIHAPUS.
// View ini sekarang murni UI + logic login. Init ada di main.dart (HomePage).
// Navigasi ke register tetap pakai Navigator.push(MaterialPageRoute(...)).

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'register_view.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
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
      appBar: AppBar(title: const Text('Login')),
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
                await FirebaseAuth.instance.signInWithEmailAndPassword(
                  email: email,
                  password: password,
                );
              } on FirebaseAuthException catch (e) {
                if (e.code == 'user-not-found') {
                  print('User tidak ditemukan');
                } else if (e.code == 'wrong-password') {
                  print('Password salah');
                } else {
                  print('Terjadi kesalahan: ${e.code}');
                }
              }
            },
            child: const Text('Login'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const RegisterView(),
                ),
              );
            },
            child: const Text('Belum punya akun? Register di sini'),
          ),
        ],
      ),
    );
  }
}
