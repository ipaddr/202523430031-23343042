// SNAPSHOT COMMIT 26 — Migrating to our Auth Service (15:55:22)
// Salin ke: lib/views/register_view.dart
//
// Perubahan:
//   - Hapus import firebase_auth.
//   - createUserWithEmailAndPassword -> AuthService.firebase().createUser(...)
//   - user?.sendEmailVerification()  -> AuthService.firebase().sendEmailVerification()
//   - Tangkap exception KITA (auth_exceptions.dart).

import 'package:flutter/material.dart';
import 'package:my_notes/constants/routes.dart';
import 'package:my_notes/services/auth/auth_exceptions.dart';
import 'package:my_notes/services/auth/auth_service.dart';
import 'package:my_notes/utilities/show_error_dialog.dart';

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
                await AuthService.firebase().createUser(
                  email: email,
                  password: password,
                );
                await AuthService.firebase().sendEmailVerification();
                Navigator.of(context).pushNamed(verifyEmailRoute);
              } on WeakPasswordAuthException {
                await showErrorDialog(context, 'Password terlalu lemah');
              } on EmailAlreadyInUseAuthException {
                await showErrorDialog(context, 'Email sudah terdaftar');
              } on InvalidEmailAuthException {
                await showErrorDialog(context, 'Format email tidak valid');
              } on GenericAuthException {
                await showErrorDialog(context, 'Gagal registrasi');
              }
            },
            child: const Text('Register'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil(
                loginRoute,
                (route) => false,
              );
            },
            child: const Text('Sudah punya akun? Login di sini'),
          ),
        ],
      ),
    );
  }
}
