import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/constants/app_constants.dart';

/// Posisi + alamat hasil deteksi GPS.
class LocatedPosition {
  const LocatedPosition({
    required this.latitude,
    required this.longitude,
    required this.address,
    this.accuracyMeters,
    this.isFallback = false,
  });

  final double latitude;
  final double longitude;
  final String address;
  final double? accuracyMeters;

  /// true jika memakai titik default karena GPS tidak tersedia.
  final bool isFallback;
}

class LocationService {
  /// Deteksi lokasi sekarang + reverse geocode ke alamat.
  /// Melempar [LocationException] dengan pesan ramah jika izin ditolak.
  Future<LocatedPosition> currentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'GPS tidak aktif. Nyalakan layanan lokasi lalu coba lagi.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak. Aktifkan izin lokasi di pengaturan aplikasi.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    return LocatedPosition(
      latitude: position.latitude,
      longitude: position.longitude,
      address: await reverseGeocode(position.latitude, position.longitude),
      accuracyMeters: position.accuracy,
    );
  }

  /// Titik default (pusat kota) ketika user memilih lewati GPS.
  LocatedPosition fallbackPosition() => const LocatedPosition(
    latitude: AppConstants.defaultLatitude,
    longitude: AppConstants.defaultLongitude,
    address: 'Pusat Kota Bandung (titik default)',
    isFallback: true,
  );

  Future<String> reverseGeocode(double latitude, double longitude) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [p.street, p.subLocality, p.locality]
            .where((s) => s != null && s.trim().isNotEmpty)
            .cast<String>()
            .toList();
        if (parts.isNotEmpty) return parts.join(', ');
      }
    } catch (_) {
      // Geocoder tidak tersedia (emulator/offline) - pakai koordinat mentah.
    }
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;

  @override
  String toString() => message;
}
