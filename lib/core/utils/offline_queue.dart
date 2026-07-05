import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Antrian submit sederhana untuk mode offline.
///
/// Draft laporan yang gagal terkirim disimpan sebagai JSON di
/// shared_preferences, lalu dikirim ulang otomatis saat koneksi kembali
/// (dipicu dari listener connectivity di provider laporan).
class OfflineQueue {
  OfflineQueue(this._prefs);

  final SharedPreferences _prefs;

  List<Map<String, dynamic>> pending() {
    final raw = _prefs.getStringList(AppConstants.prefOfflineReportQueue) ?? [];
    return raw
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .toList(growable: false);
  }

  int get length =>
      _prefs.getStringList(AppConstants.prefOfflineReportQueue)?.length ?? 0;

  Future<void> enqueue(Map<String, dynamic> payload) async {
    final raw = _prefs.getStringList(AppConstants.prefOfflineReportQueue) ?? [];
    raw.add(jsonEncode(payload));
    await _prefs.setStringList(AppConstants.prefOfflineReportQueue, raw);
  }

  Future<void> replaceAll(List<Map<String, dynamic>> items) async {
    await _prefs.setStringList(
      AppConstants.prefOfflineReportQueue,
      items.map(jsonEncode).toList(),
    );
  }

  Future<void> clear() async {
    await _prefs.remove(AppConstants.prefOfflineReportQueue);
  }
}
