import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../models/escalation_model.dart';
import '../../models/notification_model.dart';
import '../../models/rating_model.dart';
import '../../models/report_model.dart';
import '../../models/review_model.dart';
import '../../models/task_model.dart';
import '../../models/task_photo_model.dart';
import '../../models/user_model.dart';

/// Penyimpanan in-memory untuk **mode demo** (tanpa Supabase).
///
/// Data di-seed sekali per sesi aplikasi sehingga ketiga role langsung punya
/// konten untuk didemokan. Semua mutasi memicu [changes] agar stream provider
/// ikut ter-update layaknya realtime subscription.
class DemoDatabase {
  DemoDatabase._() {
    _seed();
  }

  static final DemoDatabase instance = DemoDatabase._();

  static const _uuid = Uuid();

  final users = <AppUser>[];
  final passwords = <String, String>{}; // userId -> password
  final reports = <Report>[];
  final reportTimelines = <TimelineEntry>[];
  final tasks = <FieldTask>[];
  final taskTimelines = <TimelineEntry>[];
  final taskPhotos = <TaskPhoto>[];
  final escalations = <TaskEscalation>[];
  final reviews = <TaskReview>[];
  final ratings = <ReportRating>[];
  final notifications = <AppNotification>[];
  final upvotes = <String>{}; // '$reportId:$userId'

  final _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  void notifyChanged() => _changes.add(null);

  String newId() => _uuid.v4();

  // ── Helper query ──
  AppUser? userById(String id) => users.where((u) => u.id == id).firstOrNull;

  Report? reportById(String id) => reports.where((r) => r.id == id).firstOrNull;

  FieldTask? taskById(String id) => tasks.where((t) => t.id == id).firstOrNull;

  /// Sisipkan report + petugasName pada task agar UI tidak perlu join.
  FieldTask hydrate(FieldTask task) {
    return task.copyWith(
      report: reportById(task.reportId),
      petugasName: userById(task.petugasId)?.name,
    );
  }

  void replaceUser(AppUser user) {
    final i = users.indexWhere((u) => u.id == user.id);
    if (i >= 0) users[i] = user;
  }

  void replaceReport(Report report) {
    final i = reports.indexWhere((r) => r.id == report.id);
    if (i >= 0) reports[i] = report;
  }

  void replaceTask(FieldTask task) {
    final i = tasks.indexWhere((t) => t.id == task.id);
    if (i >= 0) tasks[i] = task;
  }

  void addReportTimeline({
    required String reportId,
    required String title,
    required String description,
    required String status,
    DateTime? at,
  }) {
    reportTimelines.add(
      TimelineEntry(
        id: newId(),
        parentId: reportId,
        title: title,
        description: description,
        status: status,
        createdAt: at ?? DateTime.now(),
      ),
    );
  }

  void addTaskTimeline({
    required String taskId,
    required String title,
    required String description,
    required String status,
    DateTime? at,
  }) {
    taskTimelines.add(
      TimelineEntry(
        id: newId(),
        parentId: taskId,
        title: title,
        description: description,
        status: status,
        createdAt: at ?? DateTime.now(),
      ),
    );
  }

  void pushNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? reportId,
    String? taskId,
    DateTime? at,
  }) {
    notifications.add(
      AppNotification(
        id: newId(),
        userId: userId,
        title: title,
        body: body,
        type: type,
        reportId: reportId,
        taskId: taskId,
        createdAt: at ?? DateTime.now(),
      ),
    );
  }

  // ─── Seed data demo ────────────────────────────────────────────────────

  void _seed() {
    final now = DateTime.now();

    const wargaId = 'demo-warga-1';
    const warga2Id = 'demo-warga-2';
    const petugasId = 'demo-petugas-1';
    const petugas2Id = 'demo-petugas-2';
    const adminId = 'demo-admin-1';

    users.addAll([
      AppUser(
        id: wargaId,
        name: 'Andi Saputra',
        role: UserRole.warga,
        phone: '081234567890',
        email: 'warga@demo.id',
        reputationScore: 86,
        reportCount: 4,
        createdAt: now.subtract(const Duration(days: 120)),
      ),
      AppUser(
        id: warga2Id,
        name: 'Siti Rahma',
        role: UserRole.warga,
        phone: '081298765432',
        email: 'warga2@demo.id',
        reputationScore: 54,
        reportCount: 3,
        createdAt: now.subtract(const Duration(days: 80)),
      ),
      AppUser(
        id: petugasId,
        name: 'Budi Santoso',
        role: UserRole.petugas,
        phone: '081311112222',
        email: 'petugas@demo.id',
        dinasName: 'CV Karya Terang - Dinas PUPR',
        taskCompletedCount: 12,
        taskAvgDurationHours: 9.5,
        createdAt: now.subtract(const Duration(days: 200)),
      ),
      AppUser(
        id: petugas2Id,
        name: 'Joko Pratama',
        role: UserRole.petugas,
        phone: '081333334444',
        email: 'petugas2@demo.id',
        dinasName: 'UPT Pertamanan - DPKP',
        taskCompletedCount: 7,
        taskAvgDurationHours: 14.2,
        createdAt: now.subtract(const Duration(days: 150)),
      ),
      AppUser(
        id: adminId,
        name: 'Ratna Dewi',
        role: UserRole.admin,
        phone: '081355556666',
        email: 'admin@demo.id',
        dinasName: 'Dinas PUPR Kota Bandung',
        createdAt: now.subtract(const Duration(days: 300)),
      ),
    ]);

    for (final u in users) {
      passwords[u.id] = 'demo123';
    }

    // ── Laporan ──
    Report seedReport({
      required String id,
      required String userId,
      required ReportCategory category,
      required String description,
      required String address,
      required double lat,
      required double lng,
      required Urgency urgency,
      required ReportStatus status,
      required DateTime createdAt,
      int upvotes = 0,
      String? petugasId,
      List<String> images = const [],
    }) {
      final report = Report(
        id: id,
        userId: userId,
        category: category,
        description: description,
        address: address,
        latitude: lat,
        longitude: lng,
        urgency: urgency,
        status: status,
        createdAt: createdAt,
        upvoteCount: upvotes,
        imageUrls: images,
        assignedDinas: status == ReportStatus.newReport
            ? null
            : category.dinasName,
        assignedPetugasId: petugasId,
        reporterName: userById(userId)?.name,
      );
      reports.add(report);
      addReportTimeline(
        reportId: id,
        title: 'Laporan diterima',
        description: 'Masuk ke sistem dan mendapat nomor laporan',
        status: 'new',
        at: createdAt,
      );
      return report;
    }

    void verifiedTimeline(Report r, DateTime at) {
      addReportTimeline(
        reportId: r.id,
        title: 'Diverifikasi dan diteruskan',
        description:
            'Ke ${r.category.dinasName}, ${r.category.bidang.toLowerCase()}',
        status: 'verified',
        at: at,
      );
    }

    // r1 - baru (bisa diverifikasi/ditugaskan admin)
    seedReport(
      id: 'demo-report-1',
      userId: wargaId,
      category: ReportCategory.road,
      description:
          'Jalan berlubang besar depan SDN 3. Lubang cukup dalam dan berbahaya untuk pengendara motor, terutama saat hujan.',
      address: 'Jl. Kenanga No. 12, Sukamaju',
      lat: -6.9105,
      lng: 107.6051,
      urgency: Urgency.high,
      status: ReportStatus.newReport,
      createdAt: now.subtract(const Duration(minutes: 25)),
      upvotes: 24,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/3/39/Stra%C3%9Fensch%C3%A4den_viele_Schlagl%C3%B6cher%2C_katastrophaler_Asphaltbelag_%282024-08-11%29_05.jpg',
      ],
    );

    // r2 - sedang dikerjakan oleh Budi (progress 50%)
    final r2 = seedReport(
      id: 'demo-report-2',
      userId: wargaId,
      category: ReportCategory.lamp,
      description:
          'Lampu PJU mati total di sepanjang Jl. Merdeka Raya dekat pasar, jalan sangat gelap dan rawan saat malam.',
      address: 'Jl. Merdeka Raya, dekat pasar',
      lat: -6.9182,
      lng: 107.6140,
      urgency: Urgency.medium,
      status: ReportStatus.inProgress,
      createdAt: now.subtract(const Duration(days: 2)),
      upvotes: 18,
      petugasId: petugasId,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/thumb/3/3b/Shattered_light_fixture_3.jpg/960px-Shattered_light_fixture_3.jpg',
      ],
    );
    verifiedTimeline(r2, now.subtract(const Duration(days: 2, hours: -2)));
    addReportTimeline(
      reportId: r2.id,
      title: 'Petugas ditugaskan',
      description: 'Tim CV Karya Terang menerima tugas',
      status: 'assigned',
      at: now.subtract(const Duration(days: 1, hours: 20)),
    );
    addReportTimeline(
      reportId: r2.id,
      title: 'Sedang dikerjakan',
      description: 'Progres 50%, penggantian armatur dan kabel',
      status: 'in_progress',
      at: now.subtract(const Duration(hours: 3)),
    );

    // r3 - menunggu verifikasi (foto sudah diunggah petugas)
    final r3 = seedReport(
      id: 'demo-report-3',
      userId: wargaId,
      category: ReportCategory.trash,
      description:
          'Sampah menumpuk di lahan kosong samping minimarket, mulai berbau dan mengundang lalat.',
      address: 'Jl. Anggrek, samping minimarket',
      lat: -6.9210,
      lng: 107.6015,
      urgency: Urgency.medium,
      status: ReportStatus.pendingReview,
      createdAt: now.subtract(const Duration(days: 3)),
      upvotes: 12,
      petugasId: petugasId,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/thumb/2/24/Garbage_pile_-_panoramio.jpg/960px-Garbage_pile_-_panoramio.jpg',
      ],
    );
    verifiedTimeline(r3, now.subtract(const Duration(days: 2, hours: 22)));
    addReportTimeline(
      reportId: r3.id,
      title: 'Petugas ditugaskan',
      description: 'Tim CV Karya Terang menerima tugas',
      status: 'assigned',
      at: now.subtract(const Duration(days: 2, hours: 20)),
    );
    addReportTimeline(
      reportId: r3.id,
      title: 'Pengerjaan selesai, menunggu verifikasi',
      description: 'Foto sebelum-sesudah diunggah petugas',
      status: 'pending_review',
      at: now.subtract(const Duration(hours: 8)),
    );

    // r4 - selesai penuh
    final r4 = seedReport(
      id: 'demo-report-4',
      userId: wargaId,
      category: ReportCategory.drain,
      description:
          'Drainase tersumbat di depan ruko Melati blok B, air meluap ke jalan setiap hujan deras.',
      address: 'Ruko Melati, blok B',
      lat: -6.9078,
      lng: 107.6172,
      urgency: Urgency.high,
      status: ReportStatus.done,
      createdAt: now.subtract(const Duration(days: 6)),
      upvotes: 31,
      petugasId: petugasId,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/b/be/Saluran_Drainase_Di_Ambal_Kebumen.jpg',
      ],
    );
    verifiedTimeline(r4, now.subtract(const Duration(days: 5, hours: 20)));
    addReportTimeline(
      reportId: r4.id,
      title: 'Selesai dan terkonfirmasi',
      description: 'Disetujui dinas dan dikonfirmasi pelapor',
      status: 'done',
      at: now.subtract(const Duration(days: 4)),
    );

    // r5 - ditugaskan ke Joko (belum mulai)
    final r5 = seedReport(
      id: 'demo-report-5',
      userId: warga2Id,
      category: ReportCategory.park,
      description:
          'Pohon tumbang menutup trotoar di pintu barat Taman Cempaka, pejalan kaki harus turun ke jalan.',
      address: 'Taman Cempaka, pintu barat',
      lat: -6.9200,
      lng: 107.6205,
      urgency: Urgency.medium,
      status: ReportStatus.assigned,
      createdAt: now.subtract(const Duration(hours: 9)),
      upvotes: 9,
      petugasId: petugas2Id,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/thumb/5/55/Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg/960px-Big_broken_branches_block_the_sidewalk_and_the_road_%2850955960583%29.jpg',
      ],
    );
    verifiedTimeline(r5, now.subtract(const Duration(hours: 8)));
    addReportTimeline(
      reportId: r5.id,
      title: 'Petugas ditugaskan',
      description: 'UPT Pertamanan menerima tugas',
      status: 'assigned',
      at: now.subtract(const Duration(hours: 7)),
    );

    // r6 - terverifikasi, belum ditugaskan
    final r6 = seedReport(
      id: 'demo-report-6',
      userId: warga2Id,
      category: ReportCategory.drain,
      description:
          'Drainase tersumbat sampah di Gg. Melati III, air meluap sampai ke halaman warga saat hujan.',
      address: 'Gg. Melati III, RT 04/RW 02',
      lat: -6.9139,
      lng: 107.5968,
      urgency: Urgency.high,
      status: ReportStatus.verified,
      createdAt: now.subtract(const Duration(hours: 6)),
      upvotes: 15,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b1/Waste_in_rain_gutter_near_school_Bali.jpg/960px-Waste_in_rain_gutter_near_school_Bali.jpg',
      ],
    );
    verifiedTimeline(r6, now.subtract(const Duration(hours: 5)));

    // r7 - terkendala (escalation terbuka)
    final r7 = seedReport(
      id: 'demo-report-7',
      userId: warga2Id,
      category: ReportCategory.road,
      description:
          'Aspal mengelupas cukup panjang di tanjakan Jl. Cemara, licin ketika hujan.',
      address: 'Jl. Cemara, tanjakan RW 05',
      lat: -6.9251,
      lng: 107.6089,
      urgency: Urgency.medium,
      status: ReportStatus.blocked,
      createdAt: now.subtract(const Duration(days: 1, hours: 6)),
      upvotes: 7,
      petugasId: petugasId,
      images: [
        'https://upload.wikimedia.org/wikipedia/commons/0/00/Cracks_in_the_surface_-_geograph.org.uk_-_477638.jpg',
      ],
    );
    verifiedTimeline(r7, now.subtract(const Duration(days: 1, hours: 4)));
    addReportTimeline(
      reportId: r7.id,
      title: 'Petugas melaporkan kendala',
      description: 'Cuaca buruk, pengerjaan ditunda sementara',
      status: 'blocked',
      at: now.subtract(const Duration(hours: 5)),
    );

    // ── Tasks ──
    FieldTask seedTask({
      required String id,
      required Report report,
      required String petugasId,
      required TaskStatus status,
      required int progress,
      required DateTime createdAt,
      DateTime? startedAt,
      DateTime? completedAt,
    }) {
      final task = FieldTask(
        id: id,
        reportId: report.id,
        petugasId: petugasId,
        assignedBy: adminId,
        status: status,
        progressPercent: progress,
        slaDeadline: createdAt.add(
          Duration(hours: AppConstants.slaHoursByUrgency[report.urgency] ?? 72),
        ),
        startedAt: startedAt,
        completedAt: completedAt,
        createdAt: createdAt,
      );
      tasks.add(task);
      addTaskTimeline(
        taskId: id,
        title: 'Tugas diterima',
        description: 'Ditugaskan oleh ${userById(adminId)?.name}',
        status: 'assigned',
        at: createdAt,
      );
      return task;
    }

    final t1 = seedTask(
      id: 'demo-task-1',
      report: r2,
      petugasId: petugasId,
      status: TaskStatus.inProgress,
      progress: 50,
      createdAt: now.subtract(const Duration(days: 1, hours: 20)),
      startedAt: now.subtract(const Duration(hours: 6)),
    );
    addTaskTimeline(
      taskId: t1.id,
      title: 'Progres 50%',
      description: 'Penggantian armatur dan penarikan kabel baru',
      status: 'in_progress',
      at: now.subtract(const Duration(hours: 3)),
    );

    final t2 = seedTask(
      id: 'demo-task-2',
      report: r3,
      petugasId: petugasId,
      status: TaskStatus.pendingReview,
      progress: 100,
      createdAt: now.subtract(const Duration(days: 2, hours: 20)),
      startedAt: now.subtract(const Duration(days: 1)),
      completedAt: now.subtract(const Duration(hours: 8)),
    );
    addTaskTimeline(
      taskId: t2.id,
      title: 'Pengerjaan selesai',
      description: 'Menunggu verifikasi admin dan konfirmasi warga',
      status: 'pending_review',
      at: now.subtract(const Duration(hours: 8)),
    );
    taskPhotos.addAll([
      TaskPhoto(
        id: newId(),
        taskId: t2.id,
        type: 'before',
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/6/62/Pile_of_garbage_2.jpg/960px-Pile_of_garbage_2.jpg',
        gpsLatitude: r3.latitude + .0001,
        gpsLongitude: r3.longitude - .0001,
        gpsVerified: true,
        distanceMeters: 16,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      TaskPhoto(
        id: newId(),
        taskId: t2.id,
        type: 'after',
        imageUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/9/95/Cleaning_the_pavements_%282309763845%29.jpg/960px-Cleaning_the_pavements_%282309763845%29.jpg',
        gpsLatitude: r3.latitude + .0001,
        gpsLongitude: r3.longitude,
        gpsVerified: true,
        distanceMeters: 12,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
    ]);

    final t3 = seedTask(
      id: 'demo-task-3',
      report: r4,
      petugasId: petugasId,
      status: TaskStatus.done,
      progress: 100,
      createdAt: now.subtract(const Duration(days: 5, hours: 18)),
      startedAt: now.subtract(const Duration(days: 5)),
      completedAt: now.subtract(const Duration(days: 4, hours: 6)),
    );
    reviews.addAll([
      TaskReview(
        id: newId(),
        taskId: t3.id,
        reviewerId: adminId,
        reviewerRole: 'admin',
        decision: ReviewDecision.approved,
        notes: 'Hasil sesuai standar, saluran sudah lancar.',
        createdAt: now.subtract(const Duration(days: 4, hours: 3)),
      ),
      TaskReview(
        id: newId(),
        taskId: t3.id,
        reviewerId: wargaId,
        reviewerRole: 'warga',
        decision: ReviewDecision.approved,
        notes: 'Air sudah tidak meluap lagi. Terima kasih!',
        createdAt: now.subtract(const Duration(days: 4)),
      ),
    ]);
    addTaskTimeline(
      taskId: t3.id,
      title: 'Selesai terkonfirmasi',
      description: 'Disetujui admin dan dikonfirmasi warga',
      status: 'done',
      at: now.subtract(const Duration(days: 4)),
    );

    // Rating hasil perbaikan r4 (laporan selesai) dari beberapa warga.
    ratings.addAll([
      ReportRating(
        id: newId(),
        reportId: r4.id,
        userId: wargaId,
        stars: 5,
        comment: 'Perbaikan rapi dan cepat, air tidak meluap lagi saat hujan.',
        userName: userById(wargaId)?.name,
        createdAt: now.subtract(const Duration(days: 3, hours: 12)),
      ),
      ReportRating(
        id: newId(),
        reportId: r4.id,
        userId: warga2Id,
        stars: 4,
        comment: 'Saluran sudah lancar, semoga awet.',
        userName: userById(warga2Id)?.name,
        createdAt: now.subtract(const Duration(days: 2, hours: 6)),
      ),
    ]);

    seedTask(
      id: 'demo-task-4',
      report: r5,
      petugasId: petugas2Id,
      status: TaskStatus.assigned,
      progress: 0,
      createdAt: now.subtract(const Duration(hours: 7)),
    );

    final t5 = seedTask(
      id: 'demo-task-5',
      report: r7,
      petugasId: petugasId,
      status: TaskStatus.blocked,
      progress: 25,
      createdAt: now.subtract(const Duration(days: 1, hours: 4)),
      startedAt: now.subtract(const Duration(hours: 9)),
    );
    escalations.add(
      TaskEscalation(
        id: newId(),
        taskId: t5.id,
        type: EscalationType.weather,
        description:
            'Hujan deras sejak siang, pengaspalan tidak bisa dilakukan hari ini.',
        status: 'open',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
    );
    addTaskTimeline(
      taskId: t5.id,
      title: 'Kendala diajukan',
      description: 'Cuaca buruk, menunggu hujan reda',
      status: 'blocked',
      at: now.subtract(const Duration(hours: 5)),
    );

    // ── Upvotes milik Andi ──
    upvotes.addAll(['demo-report-6:$wargaId', 'demo-report-5:$wargaId']);

    // ── Notifikasi ──
    pushNotification(
      userId: wargaId,
      title: 'Laporanmu mulai dikerjakan',
      body:
          'Lampu PJU mati total - petugas CV Karya Terang mulai bekerja di lokasi.',
      type: 'task_progress',
      reportId: r2.id,
      at: now.subtract(const Duration(hours: 3)),
    );
    pushNotification(
      userId: wargaId,
      title: 'Menunggu konfirmasimu',
      body: 'Perbaikan "Sampah menumpuk di lahan kosong" dilaporkan selesai.',
      type: 'needs_confirmation',
      reportId: r3.id,
      at: now.subtract(const Duration(hours: 8)),
    );
    pushNotification(
      userId: wargaId,
      title: '12 warga mendukung laporanmu',
      body:
          'Sampah menumpuk di lahan kosong naik prioritas berkat dukungan warga.',
      type: 'upvote',
      reportId: r3.id,
      at: now.subtract(const Duration(days: 1, hours: 2)),
    );
    pushNotification(
      userId: petugasId,
      title: 'Tugas baru untukmu',
      body: 'Perbaikan lampu PJU Jl. Merdeka Raya, target selesai 24 jam.',
      type: 'task_assigned',
      taskId: t1.id,
      at: now.subtract(const Duration(days: 1, hours: 20)),
    );
    pushNotification(
      userId: adminId,
      title: 'Butuh verifikasi hasil kerja',
      body: 'Tugas kebersihan Jl. Anggrek selesai dikerjakan, cek foto bukti.',
      type: 'review',
      taskId: t2.id,
      at: now.subtract(const Duration(hours: 8)),
    );
    pushNotification(
      userId: adminId,
      title: 'Petugas melaporkan kendala',
      body: 'Pengaspalan Jl. Cemara tertunda karena cuaca buruk.',
      type: 'escalation',
      taskId: t5.id,
      at: now.subtract(const Duration(hours: 5)),
    );
  }
}
