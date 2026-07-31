// SNAPSHOT COMMIT 34 — Deleting Existing Notes (21:56:04)
// Salin ke: lib/views/notes/notes_list_view.dart
//
// Perubahan: tiap baris dapat tombol hapus. NotesListView TIDAK menghapus
// sendiri — ia hanya melapor lewat callback onDeleteNote, supaya widget ini
// tetap "bodoh" (dumb) & bisa dipakai ulang. Dialog konfirmasi tetap di sini.

import 'package:flutter/material.dart';
import 'package:my_notes/services/crud/notes_service.dart';
import 'package:my_notes/utilities/dialogs/delete_dialog.dart';

typedef NoteCallback = void Function(DatabaseNote note);

class NotesListView extends StatelessWidget {
  final List<DatabaseNote> notes;
  final NoteCallback onDeleteNote;

  const NotesListView({
    super.key,
    required this.notes,
    required this.onDeleteNote,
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
          trailing: IconButton(
            onPressed: () async {
              final shouldDelete = await showDeleteDialog(context);
              if (shouldDelete) {
                onDeleteNote(note);
              }
            },
            icon: const Icon(Icons.delete),
          ),
        );
      },
    );
  }
}
