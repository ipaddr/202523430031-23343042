import '../../core/constants/app_constants.dart';

/// Verifikasi hasil kerja oleh admin/warga (tabel `task_reviews`).
class TaskReview {
  const TaskReview({
    required this.id,
    required this.taskId,
    required this.reviewerId,
    required this.reviewerRole,
    required this.decision,
    required this.createdAt,
    this.notes,
  });

  final String id;
  final String taskId;
  final String reviewerId;

  /// 'admin' | 'warga'
  final String reviewerRole;
  final ReviewDecision decision;
  final String? notes;
  final DateTime createdAt;

  factory TaskReview.fromMap(Map<String, dynamic> map) {
    return TaskReview(
      id: map['id'] as String,
      taskId: map['task_id'] as String,
      reviewerId: map['reviewer_id'] as String,
      reviewerRole: (map['reviewer_role'] as String?) ?? 'admin',
      decision: ReviewDecision.fromId(map['decision'] as String?),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'reviewer_id': reviewerId,
      'reviewer_role': reviewerRole,
      'decision': decision.id,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
