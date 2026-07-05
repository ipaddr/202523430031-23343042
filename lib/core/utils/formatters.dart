import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Utilitas format tanggal/angka berbahasa Indonesia.
class Formatters {
  Formatters._();

  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    timeago.setLocaleMessages('id', timeago.IdMessages());
    timeago.setDefaultLocale('id');
    _initialized = true;
  }

  /// "10 menit yang lalu", "2 jam yang lalu", dst.
  static String relative(DateTime time) => timeago.format(time, locale: 'id');

  /// "12 Jun, 14.20"
  static String shortDateTime(DateTime time) =>
      DateFormat('d MMM, HH.mm').format(time);

  /// "12 Juni 2026"
  static String longDate(DateTime time) => DateFormat('d MMMM y').format(time);

  /// Nomor laporan yang ramah dibaca: LA-2026-0612-084
  static String reportNumber(String id, DateTime createdAt) {
    final datePart = DateFormat('yMMdd').format(createdAt);
    final suffix = id.replaceAll('-', '').substring(0, 3).toUpperCase();
    return 'LA-$datePart-$suffix';
  }

  /// "1,2 km" / "350 m"
  static String distance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
    }
    return '${meters.round()} m';
  }

  /// Sisa waktu SLA, mis. "18 jam lagi" atau "Lewat 3 jam".
  static String slaRemaining(DateTime deadline) {
    final diff = deadline.difference(DateTime.now());
    if (diff.isNegative) {
      final late = diff.abs();
      if (late.inHours >= 24) return 'Lewat ${late.inDays} hari';
      if (late.inHours >= 1) return 'Lewat ${late.inHours} jam';
      return 'Lewat ${late.inMinutes} mnt';
    }
    if (diff.inHours >= 24) return '${diff.inDays} hari lagi';
    if (diff.inHours >= 1) return '${diff.inHours} jam lagi';
    return '${diff.inMinutes} mnt lagi';
  }
}
