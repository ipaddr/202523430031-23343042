// SNAPSHOT COMMIT 14 — Login View (09:04:54)
// Salin file ini ke: lib/main.dart
// (bersama login_view.dart dan register_view.dart ke lib/views/)
//
// Ciri tahap ini: satu view satu file. Navigasi antar-view pakai
// Navigator.push(MaterialPageRoute(...)) — named route baru ada di Week 2.
// MASALAH yang disengaja: LoginView & RegisterView masing-masing meng-init
// Firebase sendiri (duplikasi) — dibereskan di commit 15.

import 'package:flutter/material.dart';

import 'views/login_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      title: 'My Notes',
      home: LoginView(),
    ),
  );
}
