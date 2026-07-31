// SNAPSHOT COMMIT 31 — Preparing to Create New Notes (20:39:21)
// Salin ke: lib/views/notes/new_note_view.dart
//
// Kerangka layar catatan baru. Logika buat + auto-save diisi di commit 32.

import 'package:flutter/material.dart';

class NewNoteView extends StatefulWidget {
  const NewNoteView({super.key});

  @override
  State<NewNoteView> createState() => _NewNoteViewState();
}

class _NewNoteViewState extends State<NewNoteView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Baru')),
      body: const Text('Tulis catatanmu di sini...'),
    );
  }
}
