import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/report_model.dart';

/// Ekspor ringkasan laporan ke CSV lalu bagikan lewat native share sheet.
/// (Excel/Google Sheets membuka CSV secara langsung.)
class CsvExporter {
  CsvExporter._();

  static String _escape(String value) {
    final cleaned = value.replaceAll('"', '""').replaceAll('\n', ' ');
    return '"$cleaned"';
  }

  static String buildReportsCsv(List<Report> reports) {
    final buffer = StringBuffer()
      ..writeln(
        'No,Tanggal,Kategori,Deskripsi,Alamat,Urgensi,Status,Dukungan,'
        'Dinas,Latitude,Longitude',
      );
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    for (var i = 0; i < reports.length; i++) {
      final r = reports[i];
      buffer.writeln(
        [
          '${i + 1}',
          dateFormat.format(r.createdAt),
          _escape(r.category.label),
          _escape(r.description),
          _escape(r.address),
          r.urgency.label,
          _escape(r.status.label),
          '${r.upvoteCount}',
          _escape(r.assignedDinas ?? '-'),
          '${r.latitude}',
          '${r.longitude}',
        ].join(','),
      );
    }
    return buffer.toString();
  }

  /// Tulis ke file sementara lalu buka share sheet.
  static Future<void> shareReports(List<Report> reports) async {
    final csv = buildReportsCsv(reports);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/laporinaja_laporan_$stamp.csv');
    await file.writeAsString('﻿$csv'); // BOM agar Excel baca UTF-8

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Ekspor laporan LaporinAja',
        text: 'Ringkasan ${reports.length} laporan fasilitas umum.',
      ),
    );
  }
}
