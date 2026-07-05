import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Konstanta bisnis aplikasi. Aturan yang mungkin berubah (radius GPS,
/// kebijakan penutupan laporan, SLA) sengaja dikumpulkan di sini.
class AppConstants {
  AppConstants._();

  /// Radius toleransi verifikasi GPS foto petugas (meter).
  static const double gpsVerificationRadiusMeters = 50;

  /// Jumlah item per halaman untuk semua list.
  static const int pageSize = 20;

  /// Kompresi foto sebelum upload.
  static const int photoMaxWidth = 1280;
  static const int photoQuality = 70; // target ukuran < 2MB

  /// Kebijakan penutupan laporan:
  /// `true`  -> status `done` butuh persetujuan admin DAN konfirmasi warga.
  /// `false` -> salah satu persetujuan saja sudah cukup.
  static const bool doneRequiresBothApprovals = true;

  /// SLA default (jam) berdasarkan urgensi laporan.
  static const Map<Urgency, int> slaHoursByUrgency = {
    Urgency.high: 24,
    Urgency.medium: 72,
    Urgency.low: 120,
  };

  /// Titik default peta (Kota Bandung) saat GPS belum tersedia.
  static const double defaultLatitude = -6.914744;
  static const double defaultLongitude = 107.609810;

  // Key shared_preferences.
  static const prefOnboardingDone = 'onboarding_done';
  static const prefDemoSessionUserId = 'demo_session_user_id';
  static const prefOfflineReportQueue = 'offline_report_queue';
}

enum UserRole {
  warga('warga', 'Warga'),
  petugas('petugas', 'Petugas Lapangan'),
  admin('admin', 'Admin Dinas');

  const UserRole(this.id, this.label);
  final String id;
  final String label;

  static UserRole fromId(String? id) => UserRole.values.firstWhere(
    (r) => r.id == id,
    orElse: () => UserRole.warga,
  );
}

enum ReportCategory {
  road(
    'road',
    'Jalan Rusak',
    Icons.add_road,
    AppColors.danger,
    AppColors.dangerLight,
    'Dinas PUPR',
    'Bidang Bina Marga',
  ),
  lamp(
    'lamp',
    'Lampu Jalan',
    Icons.lightbulb_outline,
    AppColors.warning,
    AppColors.warningLight,
    'Dinas Perhubungan',
    'Bidang PJU',
  ),
  drain(
    'drain',
    'Drainase',
    Icons.water_drop_outlined,
    AppColors.primary,
    AppColors.primaryLight,
    'Dinas PUPR',
    'Bidang Sumber Daya Air',
  ),
  trash(
    'trash',
    'Sampah',
    Icons.delete_outline,
    AppColors.purple,
    AppColors.purpleLight,
    'Dinas Lingkungan Hidup',
    'Bidang Kebersihan',
  ),
  park(
    'park',
    'Taman',
    Icons.park_outlined,
    Color(0xFF3B6D11),
    Color(0xFFE9F0DC),
    'Dinas Perumahan & Pertamanan',
    'Bidang Pertamanan',
  ),
  other(
    'other',
    'Lainnya',
    Icons.push_pin_outlined,
    AppColors.textSecondary,
    Color(0xFFEFEEE8),
    'Sekretariat Daerah',
    'Bagian Umum',
  );

  const ReportCategory(
    this.id,
    this.label,
    this.icon,
    this.color,
    this.background,
    this.dinasName,
    this.bidang,
  );

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color background;
  final String dinasName;
  final String bidang;

  static ReportCategory fromId(String? id) => ReportCategory.values.firstWhere(
    (c) => c.id == id,
    orElse: () => ReportCategory.other,
  );
}

enum ReportStatus {
  newReport('new', 'Baru', Color(0xFFB93A39), AppColors.dangerLight),
  verified(
    'verified',
    'Diverifikasi',
    Color(0xFF5B53C4),
    AppColors.purpleLight,
  ),
  assigned('assigned', 'Ditugaskan', Color(0xFF2F6AA8), AppColors.infoLight),
  inProgress(
    'in_progress',
    'Dikerjakan',
    Color(0xFFA9690D),
    AppColors.warningLight,
  ),
  blocked('blocked', 'Terkendala', Color(0xFFB93A39), AppColors.dangerLight),
  pendingReview(
    'pending_review',
    'Menunggu verifikasi',
    Color(0xFF6B63CE),
    Color(0xFFF1F0FD),
  ),
  done('done', 'Selesai', AppColors.primaryDark, AppColors.primaryLight),
  rejected('rejected', 'Ditolak', AppColors.textSecondary, Color(0xFFEFEEE8));

  const ReportStatus(this.id, this.label, this.color, this.background);

  final String id;
  final String label;
  final Color color;
  final Color background;

  static ReportStatus fromId(String? id) => ReportStatus.values.firstWhere(
    (s) => s.id == id,
    orElse: () => ReportStatus.newReport,
  );

  bool get isActive => this != done && this != rejected;
}

enum Urgency {
  low('low', 'Rendah', AppColors.primary),
  medium('medium', 'Sedang', AppColors.warning),
  high('high', 'Tinggi', AppColors.danger);

  const Urgency(this.id, this.label, this.color);
  final String id;
  final String label;
  final Color color;

  static Urgency fromId(String? id) => Urgency.values.firstWhere(
    (u) => u.id == id,
    orElse: () => Urgency.medium,
  );
}

enum TaskStatus {
  assigned('assigned', 'Baru', Color(0xFF2F6AA8), AppColors.infoLight),
  inProgress(
    'in_progress',
    'Dikerjakan',
    Color(0xFFA9690D),
    AppColors.warningLight,
  ),
  blocked('blocked', 'Terkendala', Color(0xFFB93A39), AppColors.dangerLight),
  pendingReview(
    'pending_review',
    'Menunggu review',
    Color(0xFF6B63CE),
    Color(0xFFF1F0FD),
  ),
  done('done', 'Selesai', AppColors.primaryDark, AppColors.primaryLight);

  const TaskStatus(this.id, this.label, this.color, this.background);

  final String id;
  final String label;
  final Color color;
  final Color background;

  static TaskStatus fromId(String? id) => TaskStatus.values.firstWhere(
    (s) => s.id == id,
    orElse: () => TaskStatus.assigned,
  );
}

enum EscalationType {
  material('material', 'Material kurang', Icons.inventory_2_outlined),
  access('access', 'Akses lokasi sulit', Icons.block_outlined),
  weather('weather', 'Cuaca buruk', Icons.thunderstorm_outlined),
  other('other', 'Lainnya', Icons.help_outline);

  const EscalationType(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;

  static EscalationType fromId(String? id) => EscalationType.values.firstWhere(
    (t) => t.id == id,
    orElse: () => EscalationType.other,
  );
}

enum ReviewDecision {
  approved('approved', 'Disetujui'),
  revisionRequested('revision_requested', 'Minta revisi');

  const ReviewDecision(this.id, this.label);
  final String id;
  final String label;

  static ReviewDecision fromId(String? id) => ReviewDecision.values.firstWhere(
    (d) => d.id == id,
    orElse: () => ReviewDecision.approved,
  );
}
