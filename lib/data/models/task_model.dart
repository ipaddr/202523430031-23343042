import '../../core/constants/app_constants.dart';
import 'report_model.dart';

/// Penugasan ke petugas lapangan (tabel `tasks`).
class FieldTask {
  const FieldTask({
    required this.id,
    required this.reportId,
    required this.petugasId,
    required this.assignedBy,
    required this.status,
    required this.createdAt,
    this.progressPercent = 0,
    this.slaDeadline,
    this.startedAt,
    this.completedAt,
    this.report,
    this.petugasName,
  });

  final String id;
  final String reportId;
  final String petugasId;
  final String assignedBy;
  final TaskStatus status;
  final int progressPercent;
  final DateTime? slaDeadline;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime createdAt;

  /// Laporan asal (join) - selalu diisi repository agar UI tidak perlu
  /// fetch terpisah.
  final Report? report;
  final String? petugasName;

  bool get slaOverdue =>
      slaDeadline != null &&
      status != TaskStatus.done &&
      DateTime.now().isAfter(slaDeadline!);

  Duration? get workDuration {
    if (startedAt == null) return null;
    return (completedAt ?? DateTime.now()).difference(startedAt!);
  }

  FieldTask copyWith({
    TaskStatus? status,
    int? progressPercent,
    DateTime? slaDeadline,
    DateTime? startedAt,
    DateTime? completedAt,
    Report? report,
    String? petugasName,
  }) {
    return FieldTask(
      id: id,
      reportId: reportId,
      petugasId: petugasId,
      assignedBy: assignedBy,
      status: status ?? this.status,
      progressPercent: progressPercent ?? this.progressPercent,
      slaDeadline: slaDeadline ?? this.slaDeadline,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt,
      report: report ?? this.report,
      petugasName: petugasName ?? this.petugasName,
    );
  }

  factory FieldTask.fromMap(Map<String, dynamic> map) {
    return FieldTask(
      id: map['id'] as String,
      reportId: map['report_id'] as String,
      petugasId: map['petugas_id'] as String,
      assignedBy: map['assigned_by'] as String,
      status: TaskStatus.fromId(map['status'] as String?),
      progressPercent: (map['progress_percent'] as num?)?.toInt() ?? 0,
      slaDeadline: map['sla_deadline'] != null
          ? DateTime.tryParse(map['sla_deadline'] as String)
          : null,
      startedAt: map['started_at'] != null
          ? DateTime.tryParse(map['started_at'] as String)
          : null,
      completedAt: map['completed_at'] != null
          ? DateTime.tryParse(map['completed_at'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      report: (map['reports'] is Map)
          ? Report.fromMap(Map<String, dynamic>.from(map['reports'] as Map))
          : null,
      petugasName: (map['profiles'] is Map)
          ? (map['profiles'] as Map)['name'] as String?
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'report_id': reportId,
      'petugas_id': petugasId,
      'assigned_by': assignedBy,
      'status': status.id,
      'progress_percent': progressPercent,
      'sla_deadline': slaDeadline?.toIso8601String(),
      'started_at': startedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
