// SNAPSHOT COMMIT 33 — Displaying Notes in Notes View (21:35:42)
// Salin ke: lib/views/notes/notes_list_view.dart
//
// Widget khusus untuk menampilkan daftar catatan. Sengaja dipisah dari layar
// (NotesView) supaya rapi & bisa dites sendiri. Callback delete/tap ditambahkan
// di commit 34 & 35.

import 'package:flutter/material.dart';
import 'package:my_notes/services/crud/notes_service.dart';

class NotesListView extends StatelessWidget {
  final List<DatabaseNote> notes;

  const NotesListView({
    super.key,
    required this.notes,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];
        return ListTile(
          title: Text(
            note.text,
            maxLines: 1,
            softWrap: true,
            overflow: TextOverflow.ellipsis,
          ),
        );
      },
    );
  }
}
