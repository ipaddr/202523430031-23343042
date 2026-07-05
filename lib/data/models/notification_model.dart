/// Notifikasi in-app (tabel `notifications`).
///
/// Push notification via FCM menyusul di fase 9
/// (lihat NotificationService). // TODO: integrate FCM
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.reportId,
    this.taskId,
    this.isRead = false,
  });

  final String id;
  final String userId;
  final String title;
  final String body;

  /// Jenis event: report_status | task_assigned | task_progress |
  /// needs_confirmation | escalation | upvote | review
  final String type;
  final String? reportId;
  final String? taskId;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      reportId: reportId,
      taskId: taskId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'report_status',
      reportId: map['report_id'] as String?,
      taskId: map['task_id'] as String?,
      isRead: (map['is_read'] as bool?) ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'report_id': reportId,
      'task_id': taskId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
