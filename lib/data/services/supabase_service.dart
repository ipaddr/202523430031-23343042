import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../models/notification_model.dart';
import '../models/rating_model.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import 'repositories.dart';

/// Inisialisasi + implementasi backend Supabase (auth, laporan, notifikasi).
/// Skema database: lihat `supabase/migrations/001_init.sql`.
class SupabaseService {
  SupabaseService._();

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> init() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      // Nama lama "anon key" masih dipakai di dashboard Supabase;
      // versi SDK berikutnya menamainya publishableKey.
      // ignore: deprecated_member_use
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  /// Login memakai No. HP; Supabase email-auth dipakai di balik layar
  /// dengan email sintetis agar tidak butuh provider SMS.
  static String identifierToEmail(String identifier) {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) return trimmed.toLowerCase();
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return '$digits@warga.laporinaja.app';
  }

  /// Upload file lokal ke bucket storage; kembalikan public URL.
  static Future<String> uploadImage({
    required String bucket,
    required String localPath,
    required String folder,
  }) async {
    final file = File(localPath);
    final ext = localPath.split('.').last;
    final objectPath = '$folder/${const Uuid().v4()}.$ext';
    await client.storage.from(bucket).upload(objectPath, file);
    return client.storage.from(bucket).getPublicUrl(objectPath);
  }

  static Future<void> insertNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? reportId,
    String? taskId,
  }) async {
    await client.from('notifications').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'report_id': reportId,
      'task_id': taskId,
    });
  }

  static Future<void> notifyAdmins({
    required String title,
    required String body,
    required String type,
    String? reportId,
    String? taskId,
  }) async {
    final admins = await client
        .from('profiles')
        .select('id')
        .eq('role', 'admin');
    for (final row in admins as List) {
      await insertNotification(
        userId: row['id'] as String,
        title: title,
        body: body,
        type: type,
        reportId: reportId,
        taskId: taskId,
      );
    }
  }

  static Future<void> addReportTimeline({
    required String reportId,
    required String title,
    required String description,
    required String status,
  }) async {
    await client.from('report_timeline').insert({
      'report_id': reportId,
      'title': title,
      'description': description,
      'status': status,
    });
  }
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository() {
    SupabaseService.client.auth.onAuthStateChange.listen((state) async {
      final session = state.session;
      if (session == null) {
        _current = null;
        _controller.add(null);
      } else {
        _current = await _fetchProfile(session.user.id);
        _controller.add(_current);
      }
    });
  }

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> watchAuth() => _controller.stream;

  Future<AppUser?> _fetchProfile(String userId) async {
    final row = await SupabaseService.client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return AppUser.fromMap(row);
  }

  @override
  Future<AppUser?> restoreSession() async {
    final session = SupabaseService.client.auth.currentSession;
    if (session == null) return null;
    _current = await _fetchProfile(session.user.id);
    return _current;
  }

  @override
  Future<AppUser> signIn({
    required String identifier,
    required String password,
  }) async {
    final res = await SupabaseService.client.auth.signInWithPassword(
      email: SupabaseService.identifierToEmail(identifier),
      password: password,
    );
    final user = await _fetchProfile(res.user!.id);
    if (user == null) {
      throw Exception('Profil tidak ditemukan. Hubungi admin.');
    }
    if (!user.isActive) {
      await SupabaseService.client.auth.signOut();
      throw Exception('Akun dinonaktifkan oleh admin dinas.');
    }
    _current = user;
    return user;
  }

  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final email = SupabaseService.identifierToEmail(phone);
    final res = await SupabaseService.client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name, 'phone': phone},
    );
    final userId = res.user!.id;
    // Profil dibuat oleh trigger `handle_new_user` (lihat migration).
    final user =
        await _fetchProfile(userId) ??
        AppUser(id: userId, name: name, role: UserRole.warga, phone: phone);
    _current = user;
    return user;
  }

  @override
  Future<void> signOut() => SupabaseService.client.auth.signOut();
}

class SupabaseReportRepository implements ReportRepository {
  SupabaseClient get _client => SupabaseService.client;

  @override
  Stream<List<Report>> watchAllReports() {
    return _client
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .map((rows) => rows.map(Report.fromMap).toList());
  }

  @override
  Stream<List<Report>> watchMyReports(String userId) {
    return _client
        .from('reports')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at')
        .map((rows) => rows.map(Report.fromMap).toList());
  }

  @override
  Stream<Report?> watchReport(String reportId) {
    return _client
        .from('reports')
        .stream(primaryKey: ['id'])
        .eq('id', reportId)
        .map((rows) => rows.isEmpty ? null : Report.fromMap(rows.first));
  }

  @override
  Stream<List<TimelineEntry>> watchTimeline(String reportId) {
    return _client
        .from('report_timeline')
        .stream(primaryKey: ['id'])
        .eq('report_id', reportId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map((r) => TimelineEntry.fromMap(r)).toList());
  }

  @override
  Future<Report> createReport(AppUser reporter, CreateReportInput input) async {
    final imageUrls = <String>[];
    for (final path in input.imagePaths) {
      imageUrls.add(
        await SupabaseService.uploadImage(
          bucket: 'report-photos',
          localPath: path,
          folder: 'reports/${reporter.id}',
        ),
      );
    }

    final row = await _client
        .from('reports')
        .insert({
          'user_id': reporter.id,
          'category': input.category.id,
          'category_label': input.category.label,
          'description': input.description,
          'address': input.address,
          'latitude': input.latitude,
          'longitude': input.longitude,
          'urgency': input.urgency.id,
          'is_anonymous': input.isAnonymous,
          'image_urls': imageUrls,
        })
        .select()
        .single();

    final report = Report.fromMap(row);
    await SupabaseService.addReportTimeline(
      reportId: report.id,
      title: 'Laporan diterima',
      description: 'Masuk ke sistem dan mendapat nomor laporan',
      status: 'new',
    );
    await SupabaseService.notifyAdmins(
      title: 'Laporan baru masuk',
      body: '${report.category.label} - ${report.address}',
      type: 'report_status',
      reportId: report.id,
    );
    return report;
  }

  @override
  Future<bool> toggleUpvote(String reportId, String userId) async {
    final existing = await _client
        .from('report_upvotes')
        .select('report_id')
        .eq('report_id', reportId)
        .eq('user_id', userId)
        .maybeSingle();

    if (existing == null) {
      await _client.from('report_upvotes').insert({
        'report_id': reportId,
        'user_id': userId,
      });
      await _client.rpc(
        'adjust_upvote_count',
        params: {'p_report_id': reportId, 'p_delta': 1},
      );
      return true;
    } else {
      await _client
          .from('report_upvotes')
          .delete()
          .eq('report_id', reportId)
          .eq('user_id', userId);
      await _client.rpc(
        'adjust_upvote_count',
        params: {'p_report_id': reportId, 'p_delta': -1},
      );
      return false;
    }
  }

  @override
  Future<Set<String>> upvotedReportIds(String userId) async {
    final rows = await _client
        .from('report_upvotes')
        .select('report_id')
        .eq('user_id', userId);
    return (rows as List).map((r) => r['report_id'] as String).toSet();
  }

  @override
  Future<void> verifyReport(Report report, AppUser admin) async {
    await _client
        .from('reports')
        .update({
          'status': 'verified',
          'assigned_dinas': report.category.dinasName,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', report.id);
    await SupabaseService.addReportTimeline(
      reportId: report.id,
      title: 'Diverifikasi dan diteruskan',
      description:
          'Ke ${report.category.dinasName}, ${report.category.bidang.toLowerCase()}',
      status: 'verified',
    );
    await SupabaseService.insertNotification(
      userId: report.userId,
      title: 'Laporan diverifikasi',
      body: '"${report.title}" diteruskan ke ${report.category.dinasName}.',
      type: 'report_status',
      reportId: report.id,
    );
  }

  @override
  Future<void> rejectReport(Report report, AppUser admin, String reason) async {
    await _client
        .from('reports')
        .update({
          'status': 'rejected',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', report.id);
    await SupabaseService.addReportTimeline(
      reportId: report.id,
      title: 'Laporan ditolak',
      description: reason,
      status: 'rejected',
    );
    await SupabaseService.insertNotification(
      userId: report.userId,
      title: 'Laporan ditolak',
      body: '"${report.title}" - $reason',
      type: 'report_status',
      reportId: report.id,
    );
  }

  @override
  Future<List<ReportRating>> fetchRatings(String reportId) async {
    // Join profiles untuk nama penilai (FK user_id -> profiles.id).
    final rows = await _client
        .from('report_ratings')
        .select('*, profiles(name)')
        .eq('report_id', reportId)
        .order('created_at');
    return (rows as List)
        .map((r) => ReportRating.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<void> submitRating({
    required String reportId,
    required AppUser user,
    required int stars,
    String? comment,
  }) async {
    // Upsert: satu rating per warga per laporan (unique report_id+user_id).
    await _client.from('report_ratings').upsert({
      'report_id': reportId,
      'user_id': user.id,
      'stars': stars,
      'comment': (comment?.trim().isEmpty ?? true) ? null : comment!.trim(),
    }, onConflict: 'report_id,user_id');
  }
}

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseClient get _client => SupabaseService.client;

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at')
        .map((rows) => rows.map(AppNotification.fromMap).toList());
  }

  @override
  Future<void> markAllRead(String userId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId);
  }
}
