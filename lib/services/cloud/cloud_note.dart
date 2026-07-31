// SNAPSHOT COMMIT 37 — Writing Notes to Cloud Firestore (23:40:44)
// Salin ke: lib/services/cloud/cloud_note.dart
//
// Model catatan versi cloud. Beda dengan DatabaseNote (SQLite):
//   - id-nya `documentId` bertipe String (id dokumen Firestore), bukan int.
//   - tidak ada isSyncedWithCloud (memang sudah di cloud).
// fromSnapshot mengubah satu dokumen Firestore jadi objek CloudNote.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:my_notes/services/cloud/cloud_storage_constants.dart';

@immutable
class CloudNote {
  final String documentId;
  final String ownerUserId;
  final String text;

  const CloudNote({
    required this.documentId,
    required this.ownerUserId,
    required this.text,
  });

  CloudNote.fromSnapshot(QueryDocumentSnapshot<Map<String, dynamic>> snapshot)
      : documentId = snapshot.id,
        ownerUserId = snapshot.data()[ownerUserIdFieldName] as String,
        text = snapshot.data()[textFieldName] as String;
}
