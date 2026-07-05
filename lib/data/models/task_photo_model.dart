/// Bukti foto sebelum/sesudah pengerjaan (tabel `task_photos`).
class TaskPhoto {
  const TaskPhoto({
    required this.id,
    required this.taskId,
    required this.type,
    required this.imageUrl,
    required this.createdAt,
    this.gpsLatitude,
    this.gpsLongitude,
    this.gpsVerified = false,
    this.distanceMeters,
  });

  final String id;
  final String taskId;

  /// 'before' | 'after'
  final String type;
  final String imageUrl;
  final double? gpsLatitude;
  final double? gpsLongitude;
  final bool gpsVerified;
  final double? distanceMeters;
  final DateTime createdAt;

  bool get isBefore => type == 'before';

  factory TaskPhoto.fromMap(Map<String, dynamic> map) {
    return TaskPhoto(
      id: map['id'] as String,
      taskId: map['task_id'] as String,
      type: (map['type'] as String?) ?? 'before',
      imageUrl: (map['image_url'] as String?) ?? '',
      gpsLatitude: (map['gps_latitude'] as num?)?.toDouble(),
      gpsLongitude: (map['gps_longitude'] as num?)?.toDouble(),
      gpsVerified: (map['gps_verified'] as bool?) ?? false,
      distanceMeters: (map['distance_meters'] as num?)?.toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'type': type,
      'image_url': imageUrl,
      'gps_latitude': gpsLatitude,
      'gps_longitude': gpsLongitude,
      'gps_verified': gpsVerified,
      'distance_meters': distanceMeters,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
