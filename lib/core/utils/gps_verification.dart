import 'package:geolocator/geolocator.dart';

import '../constants/app_constants.dart';

/// Hasil pengecekan jarak foto petugas terhadap titik laporan asli.
class GpsVerificationResult {
  const GpsVerificationResult({
    required this.distanceMeters,
    required this.verified,
    required this.latitude,
    required this.longitude,
  });

  final double distanceMeters;
  final bool verified;
  final double latitude;
  final double longitude;
}

class GpsVerification {
  GpsVerification._();

  /// Hitung jarak posisi petugas ke lokasi laporan dan tentukan apakah
  /// berada dalam radius toleransi ([AppConstants.gpsVerificationRadiusMeters]).
  static GpsVerificationResult verify({
    required double reportLatitude,
    required double reportLongitude,
    required double currentLatitude,
    required double currentLongitude,
    double? radiusMeters,
  }) {
    final distance = Geolocator.distanceBetween(
      reportLatitude,
      reportLongitude,
      currentLatitude,
      currentLongitude,
    );
    return GpsVerificationResult(
      distanceMeters: distance,
      verified:
          distance <=
          (radiusMeters ?? AppConstants.gpsVerificationRadiusMeters),
      latitude: currentLatitude,
      longitude: currentLongitude,
    );
  }
}
