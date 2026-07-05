import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../data/models/report_model.dart';
import '../data/models/task_model.dart';
import '../data/models/user_model.dart';
import 'app_providers.dart';
import 'report_providers.dart';

// ── Data admin ──

final allTasksProvider = StreamProvider<List<FieldTask>>(
  (ref) => ref.watch(taskRepositoryProvider).watchAllTasks(),
);

/// Task menunggu verifikasi admin.
final pendingReviewTasksProvider = Provider<List<FieldTask>>((ref) {
  final tasks = ref.watch(allTasksProvider).valueOrNull ?? const [];
  return tasks.where((t) => t.status == TaskStatus.pendingReview).toList();
});

final activePetugasProvider = FutureProvider<List<AppUser>>(
  (ref) => ref.watch(taskRepositoryProvider).fetchActivePetugas(),
);

// ── Filter kelola laporan ──

final manageStatusFilterProvider = StateProvider<ReportStatus?>((ref) => null);
final manageCategoryFilterProvider = StateProvider<ReportCategory?>(
  (ref) => null,
);
final manageUrgencyFilterProvider = StateProvider<Urgency?>((ref) => null);

final filteredManageReportsProvider = Provider<List<Report>>((ref) {
  final reports = ref.watch(allReportsProvider).valueOrNull ?? const [];
  final status = ref.watch(manageStatusFilterProvider);
  final category = ref.watch(manageCategoryFilterProvider);
  final urgency = ref.watch(manageUrgencyFilterProvider);
  return reports.where((r) {
    if (status != null && r.status != status) return false;
    if (category != null && r.category != category) return false;
    if (urgency != null && r.urgency != urgency) return false;
    return true;
  }).toList();
});

// ── Statistik dashboard ──

class CategoryPerformance {
  const CategoryPerformance({
    required this.category,
    required this.total,
    required this.done,
  });

  final ReportCategory category;
  final int total;
  final int done;

  double get ratio => total == 0 ? 0 : done / total;
}

class AdminStats {
  const AdminStats({
    required this.totalReports,
    required this.activeReports,
    required this.doneReports,
    required this.pendingReviewCount,
    required this.avgResponseHours,
    required this.categoryPerformance,
    required this.highPriority,
  });

  final int totalReports;
  final int activeReports;
  final int doneReports;
  final int pendingReviewCount;

  /// Rata-rata jam dari laporan masuk sampai petugas ditugaskan.
  final double? avgResponseHours;
  final List<CategoryPerformance> categoryPerformance;
  final List<Report> highPriority;
}

final adminStatsProvider = Provider<AdminStats>((ref) {
  final reports = ref.watch(allReportsProvider).valueOrNull ?? const [];
  final tasks = ref.watch(allTasksProvider).valueOrNull ?? const [];

  final active = reports.where((r) => r.status.isActive).length;
  final done = reports.where((r) => r.status == ReportStatus.done).length;
  final pending = tasks
      .where((t) => t.status == TaskStatus.pendingReview)
      .length;

  // Respons = jarak waktu laporan dibuat -> tugas dibuat.
  final reportById = {for (final r in reports) r.id: r};
  final responseDurations = <Duration>[];
  for (final task in tasks) {
    final report = reportById[task.reportId];
    if (report != null) {
      responseDurations.add(task.createdAt.difference(report.createdAt));
    }
  }
  double? avgResponse;
  if (responseDurations.isNotEmpty) {
    final totalMinutes = responseDurations
        .map((d) => d.inMinutes)
        .reduce((a, b) => a + b);
    avgResponse = totalMinutes / responseDurations.length / 60;
  }

  final performance =
      ReportCategory.values
          .map((c) {
            final catReports = reports.where((r) => r.category == c).toList();
            return CategoryPerformance(
              category: c,
              total: catReports.length,
              done: catReports
                  .where((r) => r.status == ReportStatus.done)
                  .length,
            );
          })
          .where((p) => p.total > 0)
          .toList()
        ..sort((a, b) => b.total.compareTo(a.total));

  final highPriority = reports
      .where((r) => r.urgency == Urgency.high && r.status.isActive)
      .toList();

  return AdminStats(
    totalReports: reports.length,
    activeReports: active,
    doneReports: done,
    pendingReviewCount: pending,
    avgResponseHours: avgResponse,
    categoryPerformance: performance,
    highPriority: highPriority,
  );
});
