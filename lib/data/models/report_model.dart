import '../../core/constants/app_constants.dart';

/// Laporan warga (tabel `reports`).
class Report {
  const Report({
    required this.id,
    required this.userId,
    required this.category,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.urgency,
    required this.status,
    required this.createdAt,
    this.isAnonymous = false,
    this.imageUrls = const [],
    this.upvoteCount = 0,
    this.assignedDinas,
    this.assignedPetugasId,
    this.updatedAt,
    this.reporterName,
  });

  final String id;
  final String userId;
  final ReportCategory category;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final Urgency urgency;
  final ReportStatus status;
  final bool isAnonymous;
  final List<String> imageUrls;
  final int upvoteCount;
  final String? assignedDinas;
  final String? assignedPetugasId;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Nama pelapor (join dari profiles; null jika anonim/mode ringkas).
  final String? reporterName;

  /// Judul ringkas yang ditampilkan di kartu: potongan awal deskripsi.
  String get title {
    final firstLine = description.split('\n').first.trim();
    if (firstLine.length <= 64) return firstLine;
    return '${firstLine.substring(0, 61)}...';
  }

  /// Perkiraan progres untuk progress bar kartu (berdasarkan status).
  double get progressValue => switch (status) {
    ReportStatus.newReport => .14,
    ReportStatus.verified => .35,
    ReportStatus.assigned => .48,
    ReportStatus.inProgress => .62,
    ReportStatus.blocked => .62,
    ReportStatus.pendingReview => .88,
    ReportStatus.done => 1,
    ReportStatus.rejected => 1,
  };

  String get stepLabel => switch (status) {
    ReportStatus.newReport => 'Langkah 1/4 - Menunggu verifikasi',
    ReportStatus.verified => 'Langkah 2/4 - Diteruskan ke dinas',
    ReportStatus.assigned => 'Langkah 3/4 - Petugas ditugaskan',
    ReportStatus.inProgress => 'Langkah 3/4 - Sedang dikerjakan',
    ReportStatus.blocked => 'Langkah 3/4 - Petugas terkendala',
    ReportStatus.pendingReview => 'Langkah 4/4 - Konfirmasi hasil',
    ReportStatus.done => 'Selesai - hasil terkonfirmasi',
    ReportStatus.rejected => 'Laporan ditolak',
  };

  Report copyWith({
    ReportStatus? status,
    Urgency? urgency,
    int? upvoteCount,
    String? assignedDinas,
    String? assignedPetugasId,
    List<String>? imageUrls,
    DateTime? updatedAt,
    String? reporterName,
  }) {
    return Report(
      id: id,
      userId: userId,
      category: category,
      description: description,
      address: address,
      latitude: latitude,
      longitude: longitude,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      isAnonymous: isAnonymous,
      imageUrls: imageUrls ?? this.imageUrls,
      upvoteCount: upvoteCount ?? this.upvoteCount,
      assignedDinas: assignedDinas ?? this.assignedDinas,
      assignedPetugasId: assignedPetugasId ?? this.assignedPetugasId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reporterName: reporterName ?? this.reporterName,
    );
  }

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      category: ReportCategory.fromId(map['category'] as String?),
      description: (map['description'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      urgency: Urgency.fromId(map['urgency'] as String?),
      status: ReportStatus.fromId(map['status'] as String?),
      isAnonymous: (map['is_anonymous'] as bool?) ?? false,
      imageUrls: ((map['image_urls'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      upvoteCount: (map['upvote_count'] as num?)?.toInt() ?? 0,
      assignedDinas: map['assigned_dinas'] as String?,
      assignedPetugasId: map['assigned_petugas_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'] as String)
          : null,
      reporterName: (map['profiles'] is Map)
          ? (map['profiles'] as Map)['name'] as String?
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'category': category.id,
      'category_label': category.label,
      'description': description,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'urgency': urgency.id,
      'status': status.id,
      'is_anonymous': isAnonymous,
      'image_urls': imageUrls,
      'upvote_count': upvoteCount,
      'assigned_dinas': assignedDinas,
      'assigned_petugas_id': assignedPetugasId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}

/// Entry riwayat status (tabel `report_timeline` / `task_timeline`).
class TimelineEntry {
  const TimelineEntry({
    required this.id,
    required this.parentId,
    required this.title,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String parentId;
  final String title;
  final String description;
  final String status;
  final DateTime createdAt;

  factory TimelineEntry.fromMap(
    Map<String, dynamic> map, {
    String parentKey = 'report_id',
  }) {
    return TimelineEntry(
      id: map['id'] as String,
      parentId: map[parentKey] as String,
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      status: (map['status'] as String?) ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap({String parentKey = 'report_id'}) {
    return {
      'id': id,
      parentKey: parentId,
      'title': title,
      'description': description,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Input pembuatan laporan (langkah 1-3 form warga).
class CreateReportInput {
  const CreateReportInput({
    required this.category,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.urgency,
    required this.isAnonymous,
    this.imagePaths = const [],
  });

  final ReportCategory category;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final Urgency urgency;
  final bool isAnonymous;

  /// Path file lokal foto (sebelum diupload ke storage).
  final List<String> imagePaths;

  Map<String, dynamic> toJson() => {
    'category': category.id,
    'description': description,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
    'urgency': urgency.id,
    'is_anonymous': isAnonymous,
    'image_paths': imagePaths,
  };

  factory CreateReportInput.fromJson(Map<String, dynamic> json) {
    return CreateReportInput(
      category: ReportCategory.fromId(json['category'] as String?),
      description: (json['description'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      urgency: Urgency.fromId(json['urgency'] as String?),
      isAnonymous: (json['is_anonymous'] as bool?) ?? false,
      imagePaths: ((json['image_paths'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
