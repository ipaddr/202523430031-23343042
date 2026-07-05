/// Penilaian warga terhadap hasil perbaikan fasilitas (tabel `report_ratings`).
///
/// Berbeda dari [TaskReview] (konfirmasi formal pelapor/admin untuk menutup
/// laporan), rating boleh diberikan oleh **warga mana pun** setelah laporan
/// berstatus `done` - satu rating per warga per laporan, bisa diperbarui.
class ReportRating {
  const ReportRating({
    required this.id,
    required this.reportId,
    required this.userId,
    required this.stars,
    this.comment,
    this.userName,
    required this.createdAt,
  });

  final String id;
  final String reportId;
  final String userId;

  /// 1..5 bintang.
  final int stars;
  final String? comment;

  /// Nama penilai (hasil join `profiles`; null bila tidak tersedia).
  final String? userName;
  final DateTime createdAt;

  factory ReportRating.fromMap(Map<String, dynamic> map) {
    // Supabase mengembalikan join profiles sebagai objek bersarang.
    final profile = map['profiles'];
    return ReportRating(
      id: map['id'] as String,
      reportId: map['report_id'] as String,
      userId: map['user_id'] as String,
      stars: (map['stars'] as num?)?.toInt() ?? 0,
      comment: map['comment'] as String?,
      userName: profile is Map ? profile['name'] as String? : null,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  /// Rata-rata bintang; 0 bila belum ada rating.
  static double average(List<ReportRating> ratings) {
    if (ratings.isEmpty) return 0;
    return ratings.fold<int>(0, (sum, r) => sum + r.stars) / ratings.length;
  }
}
