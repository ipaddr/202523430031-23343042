import '../../core/constants/app_constants.dart';

/// Kendala yang diajukan petugas (tabel `task_escalations`).
class TaskEscalation {
  const TaskEscalation({
    required this.id,
    required this.taskId,
    required this.type,
    required this.description,
    required this.status,
    required this.createdAt,
    this.imageUrl,
  });

  final String id;
  final String taskId;
  final EscalationType type;
  final String description;
  final String? imageUrl;

  /// 'open' | 'resolved'
  final String status;
  final DateTime createdAt;

  bool get isOpen => status == 'open';

  factory TaskEscalation.fromMap(Map<String, dynamic> map) {
    return TaskEscalation(
      id: map['id'] as String,
      taskId: map['task_id'] as String,
      type: EscalationType.fromId(map['type'] as String?),
      description: (map['description'] as String?) ?? '',
      imageUrl: map['image_url'] as String?,
      status: (map['status'] as String?) ?? 'open',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'type': type.id,
      'description': description,
      'image_url': imageUrl,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
