import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../models/escalation_model.dart';
import '../models/report_model.dart';
import '../models/review_model.dart';
import '../models/task_model.dart';
import '../models/task_photo_model.dart';
import '../models/user_model.dart';
import 'repositories.dart';
import 'supabase_service.dart';

/// Implementasi Supabase untuk tugas petugas lapangan:
/// CRUD tasks, foto bukti, kendala, dan review.
class SupabaseTaskRepository implements TaskRepository {
  SupabaseClient get _client => SupabaseService.client;

  /// Supabase stream tidak mendukung join, jadi setiap emisi di-"hydrate"
  /// dengan laporan & nama petugas lewat satu query tambahan.
  Future<List<FieldTask>> _hydrate(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return [];
    final tasks = rows.map(FieldTask.fromMap).toList();

    final reportIds = tasks.map((t) => t.reportId).toSet().toList();
    final petugasIds = tasks.map((t) => t.petugasId).toSet().toList();

    final reportRows = await _client
        .from('reports')
        .select()
        .inFilter('id', reportIds);
    final reports = {
      for (final r in (reportRows as List))
        r['id'] as String: Report.fromMap(Map<String, dynamic>.from(r as Map)),
    };

    final petugasRows = await _client
        .from('profiles')
        .select('id, name')
        .inFilter('id', petugasIds);
    final names = {
      for (final p in (petugasRows as List))
        p['id'] as String: p['name'] as String?,
    };

    return tasks
        .map(
          (t) => t.copyWith(
            report: reports[t.reportId],
            petugasName: names[t.petugasId],
          ),
        )
        .toList();
  }

  @override
  Stream<List<FieldTask>> watchTasksForPetugas(String petugasId) {
    return _client
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('petugas_id', petugasId)
        .order('created_at')
        .asyncMap(_hydrate);
  }

  @override
  Stream<List<FieldTask>> watchAllTasks() {
    return _client
        .from('tasks')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .asyncMap(_hydrate);
  }

  @override
  Stream<FieldTask?> watchTask(String taskId) {
    return _client
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('id', taskId)
        .asyncMap((rows) async {
          final hydrated = await _hydrate(rows);
          return hydrated.isEmpty ? null : hydrated.first;
        });
  }

  @override
  Stream<List<TimelineEntry>> watchTaskTimeline(String taskId) {
    return _client
        .from('task_timeline')
        .stream(primaryKey: ['id'])
        .eq('task_id', taskId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map((r) => TimelineEntry.fromMap(r, parentKey: 'task_id'))
              .toList(),
        );
  }

  Future<void> _addTaskTimeline({
    required String taskId,
    required String title,
    required String description,
    required String status,
  }) async {
    await _client.from('task_timeline').insert({
      'task_id': taskId,
      'title': title,
      'description': description,
      'status': status,
    });
  }

  @override
  Future<List<TaskPhoto>> fetchTaskPhotos(String taskId) async {
    final rows = await _client
        .from('task_photos')
        .select()
        .eq('task_id', taskId);
    return (rows as List)
        .map((r) => TaskPhoto.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<FieldTask?> taskForReport(String reportId) async {
    final row = await _client
        .from('tasks')
        .select()
        .eq('report_id', reportId)
        .order('created_at')
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    final hydrated = await _hydrate([row]);
    return hydrated.first;
  }

  @override
  Future<List<AppUser>> fetchActivePetugas() async {
    final rows = await _client
        .from('profiles')
        .select()
        .eq('role', 'petugas')
        .eq('is_active', true);
    return (rows as List)
        .map((r) => AppUser.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<FieldTask> assignTask({
    required Report report,
    required AppUser petugas,
    required AppUser admin,
  }) async {
    final now = DateTime.now();
    final row = await _client
        .from('tasks')
        .insert({
          'report_id': report.id,
          'petugas_id': petugas.id,
          'assigned_by': admin.id,
          'status': 'assigned',
          'sla_deadline': Workflow.slaDeadlineFor(
            report.urgency,
            now,
          ).toIso8601String(),
        })
        .select()
        .single();

    await _client
        .from('reports')
        .update({
          'status': 'assigned',
          'assigned_petugas_id': petugas.id,
          'assigned_dinas': report.assignedDinas ?? report.category.dinasName,
          'updated_at': now.toIso8601String(),
        })
        .eq('id', report.id);

    final task = FieldTask.fromMap(row);
    await SupabaseService.addReportTimeline(
      reportId: report.id,
      title: 'Petugas ditugaskan',
      description: '${petugas.name} menerima tugas',
      status: 'assigned',
    );
    await _addTaskTimeline(
      taskId: task.id,
      title: 'Tugas diterima',
      description: 'Ditugaskan oleh ${admin.name}',
      status: 'assigned',
    );
    await SupabaseService.insertNotification(
      userId: petugas.id,
      title: 'Tugas baru untukmu',
      body: '${report.category.label} - ${report.address}',
      type: 'task_assigned',
      taskId: task.id,
      reportId: report.id,
    );
    await SupabaseService.insertNotification(
      userId: report.userId,
      title: 'Petugas ditugaskan',
      body: '"${report.title}" akan dikerjakan oleh ${petugas.name}.',
      type: 'report_status',
      reportId: report.id,
    );
    return task.copyWith(report: report, petugasName: petugas.name);
  }

  @override
  Future<void> startTask(FieldTask task) async {
    final now = DateTime.now();
    final resumed = task.status == TaskStatus.blocked;

    await _client
        .from('tasks')
        .update({
          'status': 'in_progress',
          'started_at': (task.startedAt ?? now).toIso8601String(),
        })
        .eq('id', task.id);

    if (resumed) {
      await _client
          .from('task_escalations')
          .update({'status': 'resolved'})
          .eq('task_id', task.id)
          .eq('status', 'open');
    }

    await _client
        .from('reports')
        .update({'status': 'in_progress', 'updated_at': now.toIso8601String()})
        .eq('id', task.reportId);

    await SupabaseService.addReportTimeline(
      reportId: task.reportId,
      title: resumed ? 'Pengerjaan dilanjutkan' : 'Sedang dikerjakan',
      description: resumed
          ? 'Kendala teratasi, petugas kembali bekerja'
          : 'Petugas mulai bekerja di lokasi',
      status: 'in_progress',
    );
    await _addTaskTimeline(
      taskId: task.id,
      title: resumed ? 'Pengerjaan dilanjutkan' : 'Mulai dikerjakan',
      description: resumed
          ? 'Kendala ditandai selesai'
          : 'Petugas tiba dan mulai bekerja',
      status: 'in_progress',
    );
    if (task.report != null) {
      await SupabaseService.insertNotification(
        userId: task.report!.userId,
        title: resumed
            ? 'Pengerjaan laporanmu dilanjutkan'
            : 'Laporanmu mulai dikerjakan',
        body: '"${task.report!.title}" sedang ditangani petugas.',
        type: 'task_progress',
        reportId: task.reportId,
      );
    }
  }

  @override
  Future<void> updateProgress(FieldTask task, int percent) async {
    await _client
        .from('tasks')
        .update({'progress_percent': percent})
        .eq('id', task.id);
    await _addTaskTimeline(
      taskId: task.id,
      title: 'Progres $percent%',
      description: 'Diperbarui oleh petugas',
      status: 'in_progress',
    );
    if (task.report != null && percent >= 50) {
      await SupabaseService.insertNotification(
        userId: task.report!.userId,
        title: 'Progres pengerjaan $percent%',
        body: '"${task.report!.title}" - petugas memperbarui progres.',
        type: 'task_progress',
        reportId: task.reportId,
      );
    }
  }

  @override
  Future<void> completeTask({
    required FieldTask task,
    required TaskPhotoUpload before,
    required TaskPhotoUpload after,
  }) async {
    final now = DateTime.now();

    for (final upload in [before, after]) {
      final url = await SupabaseService.uploadImage(
        bucket: 'task-photos',
        localPath: upload.localPath,
        folder: 'tasks/${task.id}',
      );
      await _client.from('task_photos').insert({
        'task_id': task.id,
        'type': upload.type,
        'image_url': url,
        'gps_latitude': upload.gpsLatitude,
        'gps_longitude': upload.gpsLongitude,
        'gps_verified': upload.gpsVerified,
        'distance_meters': upload.distanceMeters,
      });
    }

    await _client
        .from('tasks')
        .update({
          'status': 'pending_review',
          'progress_percent': 100,
          'completed_at': now.toIso8601String(),
        })
        .eq('id', task.id);
    await _client
        .from('reports')
        .update({
          'status': 'pending_review',
          'updated_at': now.toIso8601String(),
        })
        .eq('id', task.reportId);

    await _addTaskTimeline(
      taskId: task.id,
      title: 'Pengerjaan selesai',
      description: 'Foto sebelum-sesudah terunggah, menunggu verifikasi',
      status: 'pending_review',
    );
    await SupabaseService.addReportTimeline(
      reportId: task.reportId,
      title: 'Pengerjaan selesai, menunggu verifikasi',
      description: 'Foto bukti diunggah petugas',
      status: 'pending_review',
    );
    if (task.report != null) {
      await SupabaseService.insertNotification(
        userId: task.report!.userId,
        title: 'Menunggu konfirmasimu',
        body: 'Perbaikan "${task.report!.title}" dilaporkan selesai.',
        type: 'needs_confirmation',
        reportId: task.reportId,
        taskId: task.id,
      );
    }
    await SupabaseService.notifyAdmins(
      title: 'Butuh verifikasi hasil kerja',
      body: 'Tugas ${task.id.substring(0, 8)} selesai, cek foto bukti.',
      type: 'review',
      taskId: task.id,
      reportId: task.reportId,
    );
  }

  @override
  Future<void> submitEscalation({
    required FieldTask task,
    required EscalationType type,
    required String description,
    String? imagePath,
  }) async {
    String? imageUrl;
    if (imagePath != null) {
      imageUrl = await SupabaseService.uploadImage(
        bucket: 'task-photos',
        localPath: imagePath,
        folder: 'escalations/${task.id}',
      );
    }
    await _client.from('task_escalations').insert({
      'task_id': task.id,
      'type': type.id,
      'description': description,
      'image_url': imageUrl,
    });
    await _client.from('tasks').update({'status': 'blocked'}).eq('id', task.id);
    await _client
        .from('reports')
        .update({
          'status': 'blocked',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', task.reportId);

    await _addTaskTimeline(
      taskId: task.id,
      title: 'Kendala diajukan',
      description: '${type.label}: $description',
      status: 'blocked',
    );
    await SupabaseService.addReportTimeline(
      reportId: task.reportId,
      title: 'Petugas melaporkan kendala',
      description: type.label,
      status: 'blocked',
    );
    await SupabaseService.notifyAdmins(
      title: 'Petugas melaporkan kendala',
      body: '${type.label} - $description',
      type: 'escalation',
      taskId: task.id,
      reportId: task.reportId,
    );
  }

  @override
  Future<List<TaskEscalation>> fetchEscalations(String taskId) async {
    final rows = await _client
        .from('task_escalations')
        .select()
        .eq('task_id', taskId);
    return (rows as List)
        .map((r) => TaskEscalation.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<void> submitReview({
    required FieldTask task,
    required AppUser reviewer,
    required ReviewDecision decision,
    String? notes,
  }) async {
    final now = DateTime.now();
    final role = reviewer.role == UserRole.admin ? 'admin' : 'warga';

    // Urutan penutupan: admin baru boleh menyetujui SETELAH warga pelapor
    // mengonfirmasi. Selain sesuai alur kepercayaan, ini memastikan pihak
    // yang menutup laporan selalu admin (diizinkan RLS meng-update tasks).
    if (role == 'admin' &&
        decision == ReviewDecision.approved &&
        AppConstants.doneRequiresBothApprovals) {
      final existing = await fetchReviews(task.id);
      final wargaApproved = existing.any(
        (r) =>
            r.reviewerRole == 'warga' && r.decision == ReviewDecision.approved,
      );
      if (!wargaApproved) {
        throw Exception(
          'Warga pelapor belum mengonfirmasi hasil. Persetujuan admin '
          'dibuka setelah konfirmasi warga.',
        );
      }
    }

    await _client.from('task_reviews').insert({
      'task_id': task.id,
      'reviewer_id': reviewer.id,
      'reviewer_role': role,
      'decision': decision.id,
      'notes': notes,
    });

    if (decision == ReviewDecision.revisionRequested) {
      await _client
          .from('tasks')
          .update({
            'status': 'in_progress',
            'progress_percent': 50,
            'completed_at': null,
          })
          .eq('id', task.id);
      await _client
          .from('reports')
          .update({
            'status': 'in_progress',
            'updated_at': now.toIso8601String(),
          })
          .eq('id', task.reportId);
      await _addTaskTimeline(
        taskId: task.id,
        title: 'Revisi diminta',
        description: notes?.isNotEmpty == true ? notes! : 'Hasil belum sesuai',
        status: 'in_progress',
      );
      await SupabaseService.addReportTimeline(
        reportId: task.reportId,
        title: 'Revisi diminta',
        description: role == 'admin'
            ? 'Admin dinas meminta perbaikan ulang'
            : 'Pelapor meminta perbaikan ulang',
        status: 'in_progress',
      );
      await SupabaseService.insertNotification(
        userId: task.petugasId,
        title: 'Revisi diminta',
        body: notes?.isNotEmpty == true
            ? notes!
            : 'Hasil pekerjaan perlu diperbaiki.',
        type: 'review',
        taskId: task.id,
      );
      return;
    }

    final reviews = await fetchReviews(task.id);
    final satisfied = Workflow.isDoneSatisfied(reviews);

    if (satisfied) {
      await _client.from('tasks').update({'status': 'done'}).eq('id', task.id);
      await _client
          .from('reports')
          .update({'status': 'done', 'updated_at': now.toIso8601String()})
          .eq('id', task.reportId);
      await _addTaskTimeline(
        taskId: task.id,
        title: 'Selesai terkonfirmasi',
        description: 'Disetujui admin dan dikonfirmasi warga',
        status: 'done',
      );
      await SupabaseService.addReportTimeline(
        reportId: task.reportId,
        title: 'Selesai dan terkonfirmasi',
        description: 'Laporan ditutup, terima kasih sudah berpartisipasi',
        status: 'done',
      );
      if (task.report != null) {
        await SupabaseService.insertNotification(
          userId: task.report!.userId,
          title: 'Laporan selesai',
          body: '"${task.report!.title}" resmi ditutup. Terima kasih!',
          type: 'report_status',
          reportId: task.reportId,
        );
      }
      await SupabaseService.insertNotification(
        userId: task.petugasId,
        title: 'Tugas selesai penuh',
        body: 'Hasil kerjamu disetujui semua pihak. Kerja bagus!',
        type: 'review',
        taskId: task.id,
      );
      // Statistik petugas diperbarui oleh trigger `update_petugas_stats`
      // (lihat migration SQL).
    } else if (role == 'admin' && task.report != null) {
      await SupabaseService.addReportTimeline(
        reportId: task.reportId,
        title: 'Disetujui admin dinas',
        description: 'Menunggu konfirmasi pelapor untuk menutup laporan',
        status: 'pending_review',
      );
      await SupabaseService.insertNotification(
        userId: task.report!.userId,
        title: 'Menunggu konfirmasimu',
        body:
            'Dinas menyetujui hasil perbaikan "${task.report!.title}". Konfirmasi sekarang.',
        type: 'needs_confirmation',
        reportId: task.reportId,
        taskId: task.id,
      );
    } else if (role == 'warga') {
      await SupabaseService.addReportTimeline(
        reportId: task.reportId,
        title: 'Dikonfirmasi pelapor',
        description: 'Menunggu persetujuan admin dinas untuk menutup laporan',
        status: 'pending_review',
      );
    }
  }

  @override
  Future<List<TaskReview>> fetchReviews(String taskId) async {
    final rows = await _client
        .from('task_reviews')
        .select()
        .eq('task_id', taskId);
    return (rows as List)
        .map((r) => TaskReview.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }
}
