import '../../core/constants/app_constants.dart';
import '../models/notification_model.dart';
import '../models/rating_model.dart';
import '../models/report_model.dart';
import '../models/review_model.dart';
import '../models/task_model.dart';
import '../models/task_photo_model.dart';
import '../models/escalation_model.dart';
import '../models/user_model.dart';

/// Foto bukti yang akan diunggah petugas beserta hasil cek GPS-nya.
class TaskPhotoUpload {
  const TaskPhotoUpload({
    required this.localPath,
    required this.type,
    this.gpsLatitude,
    this.gpsLongitude,
    this.gpsVerified = false,
    this.distanceMeters,
  });

  final String localPath;

  /// 'before' | 'after'
  final String type;
  final double? gpsLatitude;
  final double? gpsLongitude;
  final bool gpsVerified;
  final double? distanceMeters;
}

// ─── Kontrak backend ─────────────────────────────────────────────────────
// Dua implementasi: DemoRepositories (in-memory, tanpa kredensial) dan
// Supabase (lihat supabase_service.dart & task_service.dart). Provider
// memilih implementasi berdasarkan AppConfig.isDemoMode.

abstract class AuthRepository {
  /// Pulihkan sesi tersimpan saat aplikasi dibuka.
  Future<AppUser?> restoreSession();

  /// Stream user aktif; emit null saat logout.
  Stream<AppUser?> watchAuth();

  AppUser? get currentUser;

  /// [identifier] boleh nomor HP atau email.
  Future<AppUser> signIn({
    required String identifier,
    required String password,
  });

  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  });

  Future<void> signOut();
}

abstract class ReportRepository {
  /// Semua laporan publik (beranda & peta), terbaru dulu.
  Stream<List<Report>> watchAllReports();

  Stream<List<Report>> watchMyReports(String userId);

  Stream<Report?> watchReport(String reportId);

  Stream<List<TimelineEntry>> watchTimeline(String reportId);

  Future<Report> createReport(AppUser reporter, CreateReportInput input);

  /// Toggle dukungan; mengembalikan true jika sekarang ter-upvote.
  Future<bool> toggleUpvote(String reportId, String userId);

  Future<Set<String>> upvotedReportIds(String userId);

  // ── Aksi admin ──
  Future<void> verifyReport(Report report, AppUser admin);

  Future<void> rejectReport(Report report, AppUser admin, String reason);

  // ── Rating hasil perbaikan (laporan `done`) ──

  /// Semua rating sebuah laporan, terbaru dulu.
  Future<List<ReportRating>> fetchRatings(String reportId);

  /// Simpan/perbarui rating milik [user] (satu rating per warga per laporan).
  Future<void> submitRating({
    required String reportId,
    required AppUser user,
    required int stars,
    String? comment,
  });
}

abstract class TaskRepository {
  Stream<List<FieldTask>> watchTasksForPetugas(String petugasId);

  /// Semua task (admin) - untuk verifikasi & monitoring.
  Stream<List<FieldTask>> watchAllTasks();

  Stream<FieldTask?> watchTask(String taskId);

  Stream<List<TimelineEntry>> watchTaskTimeline(String taskId);

  Future<List<TaskPhoto>> fetchTaskPhotos(String taskId);

  Future<FieldTask?> taskForReport(String reportId);

  Future<List<AppUser>> fetchActivePetugas();

  Future<FieldTask> assignTask({
    required Report report,
    required AppUser petugas,
    required AppUser admin,
  });

  Future<void> startTask(FieldTask task);

  Future<void> updateProgress(FieldTask task, int percent);

  Future<void> completeTask({
    required FieldTask task,
    required TaskPhotoUpload before,
    required TaskPhotoUpload after,
  });

  Future<void> submitEscalation({
    required FieldTask task,
    required EscalationType type,
    required String description,
    String? imagePath,
  });

  Future<List<TaskEscalation>> fetchEscalations(String taskId);

  /// Review admin/warga. Repository yang menentukan apakah laporan
  /// terkunci `done` sesuai [AppConstants.doneRequiresBothApprovals].
  Future<void> submitReview({
    required FieldTask task,
    required AppUser reviewer,
    required ReviewDecision decision,
    String? notes,
  });

  Future<List<TaskReview>> fetchReviews(String taskId);
}

abstract class NotificationRepository {
  Stream<List<AppNotification>> watchNotifications(String userId);

  Future<void> markAllRead(String userId);
}

/// Aturan alur status yang dipakai kedua implementasi backend.
class Workflow {
  Workflow._();

  /// Apakah kumpulan review sudah memenuhi syarat menutup laporan.
  static bool isDoneSatisfied(List<TaskReview> reviews) {
    final approvedRoles = reviews
        .where((r) => r.decision == ReviewDecision.approved)
        .map((r) => r.reviewerRole)
        .toSet();
    if (AppConstants.doneRequiresBothApprovals) {
      return approvedRoles.contains('admin') && approvedRoles.contains('warga');
    }
    return approvedRoles.isNotEmpty;
  }

  static DateTime slaDeadlineFor(Urgency urgency, DateTime from) {
    final hours = AppConstants.slaHoursByUrgency[urgency] ?? 72;
    return from.add(Duration(hours: hours));
  }
}
