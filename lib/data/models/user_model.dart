import '../../core/constants/app_constants.dart';

/// Profil user (tabel `profiles`) - dipakai semua role.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    this.phone,
    this.email,
    this.avatarUrl,
    this.dinasName,
    this.reputationScore = 0,
    this.reportCount = 0,
    this.taskCompletedCount = 0,
    this.taskAvgDurationHours,
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final String name;
  final UserRole role;
  final String? phone;
  final String? email;
  final String? avatarUrl;
  final String? dinasName;
  final int reputationScore;
  final int reportCount;
  final int taskCompletedCount;
  final double? taskAvgDurationHours;
  final bool isActive;
  final DateTime? createdAt;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  AppUser copyWith({
    String? name,
    String? phone,
    String? email,
    String? avatarUrl,
    UserRole? role,
    String? dinasName,
    int? reputationScore,
    int? reportCount,
    int? taskCompletedCount,
    double? taskAvgDurationHours,
    bool? isActive,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      dinasName: dinasName ?? this.dinasName,
      reputationScore: reputationScore ?? this.reputationScore,
      reportCount: reportCount ?? this.reportCount,
      taskCompletedCount: taskCompletedCount ?? this.taskCompletedCount,
      taskAvgDurationHours: taskAvgDurationHours ?? this.taskAvgDurationHours,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'Tanpa nama',
      role: UserRole.fromId(map['role'] as String?),
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      dinasName: map['dinas_name'] as String?,
      reputationScore: (map['reputation_score'] as num?)?.toInt() ?? 0,
      reportCount: (map['report_count'] as num?)?.toInt() ?? 0,
      taskCompletedCount: (map['task_completed_count'] as num?)?.toInt() ?? 0,
      taskAvgDurationHours: (map['task_avg_duration_hours'] as num?)
          ?.toDouble(),
      isActive: (map['is_active'] as bool?) ?? true,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role.id,
      'phone': phone,
      'email': email,
      'avatar_url': avatarUrl,
      'dinas_name': dinasName,
      'reputation_score': reputationScore,
      'report_count': reportCount,
      'task_completed_count': taskCompletedCount,
      'task_avg_duration_hours': taskAvgDurationHours,
      'is_active': isActive,
    };
  }
}
