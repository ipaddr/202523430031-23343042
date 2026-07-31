// SNAPSHOT COMMIT 41 — Converting our Auth Process to Bloc (26:24:31)
// Salin ke: lib/views/login_view.dart
//
// View jadi "tipis": tidak ada lagi AuthService, Navigator, atau try/catch.
// Tombol hanya DISPATCH event ke AuthBloc. Error dialog belum ada (commit 42).

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_notes/services/auth/bloc/auth_bloc.dart';
import 'package:my_notes/services/auth/bloc/auth_event.dart';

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
            onPressed: () {
              final email = _email.text;
              final password = _password.text;
              context.read<AuthBloc>().add(
                    AuthEventLogIn(email, password),
                  );
            },
            child: const Text('Login'),
          ),
          TextButton(
            onPressed: () {
              context.read<AuthBloc>().add(
                    const AuthEventShouldRegister(),
                  );
            },
            child: const Text('Belum punya akun? Register di sini'),
          ),
        ],
      ),
    );
  }
}
