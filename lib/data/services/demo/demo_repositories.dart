import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../models/escalation_model.dart';
import '../../models/notification_model.dart';
import '../../models/rating_model.dart';
import '../../models/report_model.dart';
import '../../models/review_model.dart';
import '../../models/task_model.dart';
import '../../models/task_photo_model.dart';
import '../../models/user_model.dart';
import '../repositories.dart';
import 'demo_database.dart';

/// Backend **mode demo**: seluruh operasi berjalan in-memory dengan
/// [DemoDatabase], meniru perilaku Supabase (termasuk stream "realtime").
///
/// Akun demo (password semua: `demo123`):
///   warga@demo.id / 081234567890  -> role warga
///   petugas@demo.id / 081311112222 -> role petugas
///   admin@demo.id / 081355556666  -> role admin

String _normalizePhone(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._prefs);

  final SharedPreferences _prefs;
  final _db = DemoDatabase.instance;
  final _controller = StreamController<AppUser?>.broadcast();

  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> watchAuth() => _controller.stream;

  void _emit(AppUser? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  Future<AppUser?> restoreSession() async {
    final savedId = _prefs.getString(AppConstants.prefDemoSessionUserId);
    if (savedId == null) return null;
    final user = _db.userById(savedId);
    _current = user;
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final id = identifier.trim().toLowerCase();
    final phone = _normalizePhone(identifier);
    final user = _db.users.where((u) {
      final matchEmail = u.email?.toLowerCase() == id;
      final matchPhone =
          phone.isNotEmpty && _normalizePhone(u.phone ?? '') == phone;
      return matchEmail || matchPhone;
    }).firstOrNull;

    if (user == null) {
      throw Exception('Akun tidak ditemukan. Coba akun demo: warga@demo.id');
    }
    if (!user.isActive) {
      throw Exception('Akun dinonaktifkan oleh admin dinas.');
    }
    if (_db.passwords[user.id] != password) {
      throw Exception('Password salah. Password akun demo: demo123');
    }

    await _prefs.setString(AppConstants.prefDemoSessionUserId, user.id);
    _emit(user);
    return user;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final normalized = _normalizePhone(phone);
    final exists = _db.users.any(
      (u) => _normalizePhone(u.phone ?? '') == normalized,
    );
    if (exists) {
      throw Exception('Nomor HP sudah terdaftar. Silakan masuk.');
    }

    final user = AppUser(
      id: _db.newId(),
      name: name.trim(),
      role: UserRole.warga,
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    _db.users.add(user);
    _db.passwords[user.id] = password;
    _db.notifyChanged();

    await _prefs.setString(AppConstants.prefDemoSessionUserId, user.id);
    _emit(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    await _prefs.remove(AppConstants.prefDemoSessionUserId);
    _emit(null);
  }
}

/// Stream helper: emit hasil [compute] sekarang dan setiap ada perubahan db.
Stream<T> _watch<T>(DemoDatabase db, T Function() compute) async* {
  yield compute();
  await for (final _ in db.changes) {
    yield compute();
  }
}

class DemoReportRepository implements ReportRepository {
  final _db = DemoDatabase.instance;

  List<Report> _sorted(Iterable<Report> items) {
    final list = items.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Stream<List<Report>> watchAllReports() =>
      _watch(_db, () => _sorted(_db.reports));

  @override
  Stream<List<Report>> watchMyReports(String userId) =>
      _watch(_db, () => _sorted(_db.reports.where((r) => r.userId == userId)));

  @override
  Stream<Report?> watchReport(String reportId) =>
      _watch(_db, () => _db.reportById(reportId));

  @override
  Stream<List<TimelineEntry>> watchTimeline(String reportId) => _watch(_db, () {
    final list =
        _db.reportTimelines.where((t) => t.parentId == reportId).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  });

  @override
  Future<Report> createReport(AppUser reporter, CreateReportInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final now = DateTime.now();
    final report = Report(
      id: _db.newId(),
      userId: reporter.id,
      category: input.category,
      description: input.description,
      address: input.address,
      latitude: input.latitude,
      longitude: input.longitude,
      urgency: input.urgency,
      status: ReportStatus.newReport,
      isAnonymous: input.isAnonymous,
      imageUrls: input.imagePaths,
      createdAt: now,
      reporterName: reporter.name,
    );
    _db.reports.add(report);
    _db.addReportTimeline(
      reportId: report.id,
      title: 'Laporan diterima',
      description: 'Masuk ke sistem dan mendapat nomor laporan',
      status: 'new',
    );
    _db.replaceUser(reporter.copyWith(reportCount: reporter.reportCount + 1));

    // Beritahu admin ada laporan baru.
    for (final admin in _db.users.where((u) => u.role == UserRole.admin)) {
      _db.pushNotification(
        userId: admin.id,
        title: 'Laporan baru masuk',
        body: '${report.category.label} - ${report.address}',
        type: 'report_status',
        reportId: report.id,
      );
    }
    _db.notifyChanged();
    return report;
  }

  @override
  Future<bool> toggleUpvote(String reportId, String userId) async {
    final key = '$reportId:$userId';
    final report = _db.reportById(reportId);
    if (report == null) return false;

    final nowUpvoted = !_db.upvotes.contains(key);
    if (nowUpvoted) {
      _db.upvotes.add(key);
      _db.replaceReport(report.copyWith(upvoteCount: report.upvoteCount + 1));
    } else {
      _db.upvotes.remove(key);
      _db.replaceReport(
        report.copyWith(
          upvoteCount: (report.upvoteCount - 1).clamp(0, 1 << 31),
        ),
      );
    }
    _db.notifyChanged();
    return nowUpvoted;
  }

  @override
  Future<Set<String>> upvotedReportIds(String userId) async {
    return _db.upvotes
        .where((k) => k.endsWith(':$userId'))
        .map((k) => k.split(':').first)
        .toSet();
  }

  @override
  Future<void> verifyReport(Report report, AppUser admin) async {
    _db.replaceReport(
      report.copyWith(
        status: ReportStatus.verified,
        assignedDinas: report.category.dinasName,
        updatedAt: DateTime.now(),
      ),
    );
    _db.addReportTimeline(
      reportId: report.id,
      title: 'Diverifikasi dan diteruskan',
      description:
          'Ke ${report.category.dinasName}, ${report.category.bidang.toLowerCase()}',
      status: 'verified',
    );
    _db.pushNotification(
      userId: report.userId,
      title: 'Laporan diverifikasi',
      body: '"${report.title}" diteruskan ke ${report.category.dinasName}.',
      type: 'report_status',
      reportId: report.id,
    );
    _db.notifyChanged();
  }

  @override
  Future<void> rejectReport(Report report, AppUser admin, String reason) async {
    _db.replaceReport(
      report.copyWith(status: ReportStatus.rejected, updatedAt: DateTime.now()),
    );
    _db.addReportTimeline(
      reportId: report.id,
      title: 'Laporan ditolak',
      description: reason,
      status: 'rejected',
    );
    _db.pushNotification(
      userId: report.userId,
      title: 'Laporan ditolak',
      body: '"${report.title}" - $reason',
      type: 'report_status',
      reportId: report.id,
    );
    _db.notifyChanged();
  }

  @override
  Future<List<ReportRating>> fetchRatings(String reportId) async {
    final list = _db.ratings.where((r) => r.reportId == reportId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> submitRating({
    required String reportId,
    required AppUser user,
    required int stars,
    String? comment,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Satu rating per warga per laporan: hapus milik lama lalu tambah baru.
    _db.ratings.removeWhere(
      (r) => r.reportId == reportId && r.userId == user.id,
    );
    _db.ratings.add(
      ReportRating(
        id: _db.newId(),
        reportId: reportId,
        userId: user.id,
        stars: stars,
        comment: (comment?.trim().isEmpty ?? true) ? null : comment!.trim(),
        userName: user.name,
        createdAt: DateTime.now(),
      ),
    );
    _db.notifyChanged();
  }
}

class DemoTaskRepository implements TaskRepository {
  final _db = DemoDatabase.instance;

  List<FieldTask> _sortedHydrated(Iterable<FieldTask> items) {
    final list = items.map(_db.hydrate).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Stream<List<FieldTask>> watchTasksForPetugas(String petugasId) => _watch(
    _db,
    () => _sortedHydrated(_db.tasks.where((t) => t.petugasId == petugasId)),
  );

  @override
  Stream<List<FieldTask>> watchAllTasks() =>
      _watch(_db, () => _sortedHydrated(_db.tasks));

  @override
  Stream<FieldTask?> watchTask(String taskId) => _watch(_db, () {
    final task = _db.taskById(taskId);
    return task == null ? null : _db.hydrate(task);
  });

  @override
  Stream<List<TimelineEntry>> watchTaskTimeline(String taskId) => _watch(
    _db,
    () {
      final list = _db.taskTimelines.where((t) => t.parentId == taskId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    },
  );

  @override
  Future<List<TaskPhoto>> fetchTaskPhotos(String taskId) async {
    return _db.taskPhotos.where((p) => p.taskId == taskId).toList();
  }

  @override
  Future<FieldTask?> taskForReport(String reportId) async {
    final task = _db.tasks.where((t) => t.reportId == reportId).lastOrNull;
    return task == null ? null : _db.hydrate(task);
  }

  @override
  Future<List<AppUser>> fetchActivePetugas() async {
    return _db.users
        .where((u) => u.role == UserRole.petugas && u.isActive)
        .toList();
  }

  @override
  Future<FieldTask> assignTask({
    required Report report,
    required AppUser petugas,
    required AppUser admin,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    final task = FieldTask(
      id: _db.newId(),
      reportId: report.id,
      petugasId: petugas.id,
      assignedBy: admin.id,
      status: TaskStatus.assigned,
      slaDeadline: Workflow.slaDeadlineFor(report.urgency, now),
      createdAt: now,
    );
    _db.tasks.add(task);
    _db.replaceReport(
      report.copyWith(
        status: ReportStatus.assigned,
        assignedPetugasId: petugas.id,
        assignedDinas: report.assignedDinas ?? report.category.dinasName,
        updatedAt: now,
      ),
    );
    _db.addReportTimeline(
      reportId: report.id,
      title: 'Petugas ditugaskan',
      description: '${petugas.name} menerima tugas',
      status: 'assigned',
    );
    _db.addTaskTimeline(
      taskId: task.id,
      title: 'Tugas diterima',
      description: 'Ditugaskan oleh ${admin.name}',
      status: 'assigned',
    );
    _db.pushNotification(
      userId: petugas.id,
      title: 'Tugas baru untukmu',
      body: '${report.category.label} - ${report.address}',
      type: 'task_assigned',
      taskId: task.id,
      reportId: report.id,
    );
    _db.pushNotification(
      userId: report.userId,
      title: 'Petugas ditugaskan',
      body: '"${report.title}" akan dikerjakan oleh ${petugas.name}.',
      type: 'report_status',
      reportId: report.id,
    );
    _db.notifyChanged();
    return _db.hydrate(task);
  }

  @override
  Future<void> startTask(FieldTask task) async {
    final now = DateTime.now();
    final resumed = task.status == TaskStatus.blocked;
    _db.replaceTask(
      task.copyWith(
        status: TaskStatus.inProgress,
        startedAt: task.startedAt ?? now,
        progressPercent: task.progressPercent == 0 ? 0 : task.progressPercent,
      ),
    );

    // Tutup kendala terbuka saat pengerjaan dilanjutkan.
    if (resumed) {
      for (var i = 0; i < _db.escalations.length; i++) {
        final e = _db.escalations[i];
        if (e.taskId == task.id && e.isOpen) {
          _db.escalations[i] = TaskEscalation(
            id: e.id,
            taskId: e.taskId,
            type: e.type,
            description: e.description,
            imageUrl: e.imageUrl,
            status: 'resolved',
            createdAt: e.createdAt,
          );
        }
      }
    }

    final report = _db.reportById(task.reportId);
    if (report != null) {
      _db.replaceReport(
        report.copyWith(status: ReportStatus.inProgress, updatedAt: now),
      );
      _db.addReportTimeline(
        reportId: report.id,
        title: resumed ? 'Pengerjaan dilanjutkan' : 'Sedang dikerjakan',
        description: resumed
            ? 'Kendala teratasi, petugas kembali bekerja'
            : 'Petugas mulai bekerja di lokasi',
        status: 'in_progress',
      );
      _db.pushNotification(
        userId: report.userId,
        title: resumed
            ? 'Pengerjaan laporanmu dilanjutkan'
            : 'Laporanmu mulai dikerjakan',
        body: '"${report.title}" sedang ditangani petugas.',
        type: 'task_progress',
        reportId: report.id,
      );
    }
    _db.addTaskTimeline(
      taskId: task.id,
      title: resumed ? 'Pengerjaan dilanjutkan' : 'Mulai dikerjakan',
      description: resumed
          ? 'Kendala ditandai selesai'
          : 'Petugas tiba dan mulai bekerja',
      status: 'in_progress',
    );
    _db.notifyChanged();
  }

  @override
  Future<void> updateProgress(FieldTask task, int percent) async {
    _db.replaceTask(task.copyWith(progressPercent: percent));
    _db.addTaskTimeline(
      taskId: task.id,
      title: 'Progres $percent%',
      description: 'Diperbarui oleh petugas',
      status: 'in_progress',
    );
    final report = _db.reportById(task.reportId);
    if (report != null && percent >= 50) {
      _db.pushNotification(
        userId: report.userId,
        title: 'Progres pengerjaan $percent%',
        body: '"${report.title}" - petugas memperbarui progres.',
        type: 'task_progress',
        reportId: report.id,
      );
    }
    _db.notifyChanged();
  }

  @override
  Future<void> completeTask({
    required FieldTask task,
    required TaskPhotoUpload before,
    required TaskPhotoUpload after,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final now = DateTime.now();

    for (final upload in [before, after]) {
      _db.taskPhotos.add(
        TaskPhoto(
          id: _db.newId(),
          taskId: task.id,
          type: upload.type,
          imageUrl: upload.localPath,
          gpsLatitude: upload.gpsLatitude,
          gpsLongitude: upload.gpsLongitude,
          gpsVerified: upload.gpsVerified,
          distanceMeters: upload.distanceMeters,
          createdAt: now,
        ),
      );
    }

    _db.replaceTask(
      task.copyWith(
        status: TaskStatus.pendingReview,
        progressPercent: 100,
        completedAt: now,
      ),
    );
    _db.addTaskTimeline(
      taskId: task.id,
      title: 'Pengerjaan selesai',
      description: 'Foto sebelum-sesudah terunggah, menunggu verifikasi',
      status: 'pending_review',
    );

    final report = _db.reportById(task.reportId);
    if (report != null) {
      _db.replaceReport(
        report.copyWith(status: ReportStatus.pendingReview, updatedAt: now),
      );
      _db.addReportTimeline(
        reportId: report.id,
        title: 'Pengerjaan selesai, menunggu verifikasi',
        description: 'Foto bukti diunggah petugas',
        status: 'pending_review',
      );
      _db.pushNotification(
        userId: report.userId,
        title: 'Menunggu konfirmasimu',
        body: 'Perbaikan "${report.title}" dilaporkan selesai.',
        type: 'needs_confirmation',
        reportId: report.id,
        taskId: task.id,
      );
      for (final admin in _db.users.where((u) => u.role == UserRole.admin)) {
        _db.pushNotification(
          userId: admin.id,
          title: 'Butuh verifikasi hasil kerja',
          body: '"${report.title}" selesai dikerjakan, cek foto bukti.',
          type: 'review',
          taskId: task.id,
          reportId: report.id,
        );
      }
    }
    _db.notifyChanged();
  }

  @override
  Future<void> submitEscalation({
    required FieldTask task,
    required EscalationType type,
    required String description,
    String? imagePath,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _db.escalations.add(
      TaskEscalation(
        id: _db.newId(),
        taskId: task.id,
        type: type,
        description: description,
        imageUrl: imagePath,
        status: 'open',
        createdAt: DateTime.now(),
      ),
    );
    _db.replaceTask(task.copyWith(status: TaskStatus.blocked));
    _db.addTaskTimeline(
      taskId: task.id,
      title: 'Kendala diajukan',
      description: '${type.label}: $description',
      status: 'blocked',
    );

    final report = _db.reportById(task.reportId);
    if (report != null) {
      _db.replaceReport(
        report.copyWith(
          status: ReportStatus.blocked,
          updatedAt: DateTime.now(),
        ),
      );
      _db.addReportTimeline(
        reportId: report.id,
        title: 'Petugas melaporkan kendala',
        description: type.label,
        status: 'blocked',
      );
      for (final admin in _db.users.where((u) => u.role == UserRole.admin)) {
        _db.pushNotification(
          userId: admin.id,
          title: 'Petugas melaporkan kendala',
          body: '"${report.title}" - ${type.label}.',
          type: 'escalation',
          taskId: task.id,
          reportId: report.id,
        );
      }
    }
    _db.notifyChanged();
  }

  @override
  Future<List<TaskEscalation>> fetchEscalations(String taskId) async {
    return _db.escalations.where((e) => e.taskId == taskId).toList();
  }

  @override
  Future<void> submitReview({
    required FieldTask task,
    required AppUser reviewer,
    required ReviewDecision decision,
    String? notes,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final now = DateTime.now();
    final role = reviewer.role == UserRole.admin ? 'admin' : 'warga';

    // Urutan penutupan: admin baru boleh menyetujui SETELAH warga pelapor
    // mengonfirmasi (konsisten dengan implementasi Supabase).
    if (role == 'admin' &&
        decision == ReviewDecision.approved &&
        AppConstants.doneRequiresBothApprovals) {
      final wargaApproved = _db.reviews.any(
        (r) =>
            r.taskId == task.id &&
            r.reviewerRole == 'warga' &&
            r.decision == ReviewDecision.approved,
      );
      if (!wargaApproved) {
        throw Exception(
          'Warga pelapor belum mengonfirmasi hasil. Persetujuan admin '
          'dibuka setelah konfirmasi warga.',
        );
      }
    }

    _db.reviews.add(
      TaskReview(
        id: _db.newId(),
        taskId: task.id,
        reviewerId: reviewer.id,
        reviewerRole: role,
        decision: decision,
        notes: notes,
        createdAt: now,
      ),
    );

    final report = _db.reportById(task.reportId);
    final petugas = _db.userById(task.petugasId);

    if (decision == ReviewDecision.revisionRequested) {
      _db.replaceTask(
        task.copyWith(
          status: TaskStatus.inProgress,
          progressPercent: 50,
          completedAt: null,
        ),
      );
      _db.addTaskTimeline(
        taskId: task.id,
        title: 'Revisi diminta',
        description: notes?.isNotEmpty == true
            ? notes!
            : 'Hasil belum sesuai, mohon diperbaiki',
        status: 'in_progress',
      );
      if (report != null) {
        _db.replaceReport(
          report.copyWith(status: ReportStatus.inProgress, updatedAt: now),
        );
        _db.addReportTimeline(
          reportId: report.id,
          title: 'Revisi diminta',
          description: role == 'admin'
              ? 'Admin dinas meminta perbaikan ulang'
              : 'Pelapor meminta perbaikan ulang',
          status: 'in_progress',
        );
      }
      if (petugas != null) {
        _db.pushNotification(
          userId: petugas.id,
          title: 'Revisi diminta',
          body: notes?.isNotEmpty == true
              ? notes!
              : 'Hasil pekerjaan perlu diperbaiki.',
          type: 'review',
          taskId: task.id,
        );
      }
      _db.notifyChanged();
      return;
    }

    // Disetujui - cek apakah kedua pihak sudah menyetujui.
    final allReviews = _db.reviews.where((r) => r.taskId == task.id).toList();
    final satisfied = Workflow.isDoneSatisfied(allReviews);

    if (satisfied) {
      _db.replaceTask(task.copyWith(status: TaskStatus.done));
      _db.addTaskTimeline(
        taskId: task.id,
        title: 'Selesai terkonfirmasi',
        description: 'Disetujui admin dan dikonfirmasi warga',
        status: 'done',
      );
      if (report != null) {
        _db.replaceReport(
          report.copyWith(status: ReportStatus.done, updatedAt: now),
        );
        _db.addReportTimeline(
          reportId: report.id,
          title: 'Selesai dan terkonfirmasi',
          description: 'Laporan ditutup, terima kasih sudah berpartisipasi',
          status: 'done',
        );
        _db.pushNotification(
          userId: report.userId,
          title: 'Laporan selesai',
          body: '"${report.title}" resmi ditutup. Terima kasih!',
          type: 'report_status',
          reportId: report.id,
        );
        final reporter = _db.userById(report.userId);
        if (reporter != null) {
          _db.replaceUser(
            reporter.copyWith(reputationScore: reporter.reputationScore + 2),
          );
        }
      }
      if (petugas != null) {
        final duration = task.workDuration;
        final newCount = petugas.taskCompletedCount + 1;
        final prevAvg = petugas.taskAvgDurationHours ?? 0;
        final newAvg = duration == null
            ? petugas.taskAvgDurationHours
            : ((prevAvg * petugas.taskCompletedCount) +
                      duration.inMinutes / 60) /
                  newCount;
        _db.replaceUser(
          petugas.copyWith(
            taskCompletedCount: newCount,
            taskAvgDurationHours: newAvg,
          ),
        );
        _db.pushNotification(
          userId: petugas.id,
          title: 'Tugas selesai penuh',
          body: 'Hasil kerjamu disetujui semua pihak. Kerja bagus!',
          type: 'review',
          taskId: task.id,
        );
      }
    } else if (role == 'admin' && report != null) {
      // Admin sudah setuju, tinggal menunggu konfirmasi warga.
      _db.addReportTimeline(
        reportId: report.id,
        title: 'Disetujui admin dinas',
        description: 'Menunggu konfirmasi pelapor untuk menutup laporan',
        status: 'pending_review',
      );
      _db.pushNotification(
        userId: report.userId,
        title: 'Menunggu konfirmasimu',
        body:
            'Dinas menyetujui hasil perbaikan "${report.title}". Konfirmasi sekarang.',
        type: 'needs_confirmation',
        reportId: report.id,
        taskId: task.id,
      );
    } else if (role == 'warga' && report != null) {
      _db.addReportTimeline(
        reportId: report.id,
        title: 'Dikonfirmasi pelapor',
        description: 'Menunggu persetujuan admin dinas untuk menutup laporan',
        status: 'pending_review',
      );
    }
    _db.notifyChanged();
  }

  @override
  Future<List<TaskReview>> fetchReviews(String taskId) async {
    return _db.reviews.where((r) => r.taskId == taskId).toList();
  }
}

class DemoNotificationRepository implements NotificationRepository {
  final _db = DemoDatabase.instance;

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) =>
      _watch(_db, () {
        final list = _db.notifications.where((n) => n.userId == userId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<void> markAllRead(String userId) async {
    for (var i = 0; i < _db.notifications.length; i++) {
      final n = _db.notifications[i];
      if (n.userId == userId && !n.isRead) {
        _db.notifications[i] = n.copyWith(isRead: true);
      }
    }
    _db.notifyChanged();
  }
}
