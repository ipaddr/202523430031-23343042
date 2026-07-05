import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';

/// Sumber hasil klasifikasi foto.
enum AiSource {
  /// Gemini Vision (butuh API key + kuota).
  gemini,

  /// Google ML Kit on-device (gratis, tanpa key).
  mlkit,
}

/// Hasil klasifikasi foto laporan.
class AiClassification {
  const AiClassification({
    required this.category,
    required this.confidence,
    this.fromStub = false,
    this.source,
  });

  final ReportCategory category;

  /// 0..1
  final double confidence;

  /// `true` bila tidak ada AI yang bisa mengenali (user pilih manual).
  final bool fromStub;

  /// Sumber hasil (null jika stub/manual).
  final AiSource? source;
}

/// Hasil verifikasi foto penyelesaian.
class AiPhotoVerification {
  const AiPhotoVerification({
    required this.matches,
    required this.reason,
    this.fromStub = false,
  });

  final bool matches;
  final String reason;
  final bool fromStub;
}

/// Integrasi Gemini Vision:
/// 1. Klasifikasi foto laporan -> auto-isi kategori (user bisa override).
/// 2. Verifikasi foto "sesudah" petugas -> lapisan tambahan selain GPS.
///
/// Jika GEMINI_API_KEY belum di-set, kedua fungsi memakai stub agar alur
/// aplikasi tetap jalan penuh. // TODO: integrate Gemini Vision di produksi
/// via Supabase Edge Function agar API key tidak tertanam di aplikasi.
class AiService {
  AiService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  static const _model = 'gemini-2.0-flash';
  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';

  /// Klasifikasi foto laporan secara hybrid:
  /// 1. **Gemini Vision** bila `GEMINI_API_KEY` tersedia dan panggilan berhasil.
  /// 2. **ML Kit on-device** (gratis, tanpa key) sebagai fallback.
  /// 3. **Manual** (stub) bila keduanya tidak mengenali kategori.
  Future<AiClassification> classifyReportImage(String imagePath) async {
    debugPrint(
      'AiService.classify: geminiConfigured=${AppConfig.isGeminiConfigured}, '
      'keyLen=${AppConfig.geminiApiKey.length}',
    );

    // 1. Gemini (bila dikonfigurasi).
    if (AppConfig.isGeminiConfigured) {
      final gemini = await _classifyWithGemini(imagePath);
      if (gemini != null) return gemini;
      // Gemini gagal (mis. kuota habis) -> lanjut ke ML Kit.
    }

    // 2. ML Kit on-device.
    final mlkit = await _classifyWithMlKit(imagePath);
    if (mlkit != null) return mlkit;

    // 3. Tidak ada yang mengenali -> user pilih manual.
    return const AiClassification(
      category: ReportCategory.other,
      confidence: 0,
      fromStub: true,
    );
  }

  /// Panggil Gemini Vision. Return `null` bila gagal (agar bisa fallback).
  Future<AiClassification?> _classifyWithGemini(String imagePath) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      final response = await _dio.post(
        '$_endpoint?key=${AppConfig.geminiApiKey}',
        data: {
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'Klasifikasikan foto kerusakan fasilitas umum ini ke '
                      'salah satu kategori: road, lamp, drain, trash, park, other. '
                      'Jawab HANYA JSON: {"category":"...","confidence":0.0}',
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Encode(bytes),
                  },
                },
              ],
            },
          ],
          'generationConfig': {'temperature': 0},
        },
      );

      final text =
          response.data['candidates'][0]['content']['parts'][0]['text']
              as String;
      final json =
          jsonDecode(
                text.replaceAll('```json', '').replaceAll('```', '').trim(),
              )
              as Map<String, dynamic>;
      return AiClassification(
        category: ReportCategory.fromId(json['category'] as String?),
        confidence: (json['confidence'] as num?)?.toDouble() ?? .5,
        source: AiSource.gemini,
      );
    } catch (e) {
      debugPrint('AiService._classifyWithGemini gagal: ${_errorMessage(e)}');
      return null;
    }
  }

  /// Klasifikasi on-device dengan ML Kit Image Labeling. Return `null` bila
  /// tidak ada label yang bisa dipetakan ke kategori laporan.
  Future<AiClassification?> _classifyWithMlKit(String imagePath) async {
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.5),
    );
    try {
      final labels = await labeler.processImage(
        InputImage.fromFilePath(imagePath),
      );
      ReportCategory? best;
      var bestConfidence = 0.0;
      for (final label in labels) {
        final category = mapLabelToCategory(label.label);
        if (category != null && label.confidence > bestConfidence) {
          best = category;
          bestConfidence = label.confidence;
        }
      }
      debugPrint(
        'AiService._classifyWithMlKit: labels='
        '${labels.map((l) => '${l.label}(${l.confidence.toStringAsFixed(2)})').join(', ')} '
        '-> ${best?.id ?? 'tidak cocok'}',
      );
      if (best == null) return null;
      return AiClassification(
        category: best,
        confidence: bestConfidence,
        source: AiSource.mlkit,
      );
    } catch (e) {
      debugPrint('AiService._classifyWithMlKit gagal: $e');
      return null;
    } finally {
      await labeler.close();
    }
  }

  /// Petakan label generik ML Kit ke [ReportCategory]. Urutan cek penting:
  /// label spesifik (lampu) didahulukan sebelum yang umum (jalan).
  @visibleForTesting
  ReportCategory? mapLabelToCategory(String label) {
    final l = label.toLowerCase();
    bool has(List<String> keywords) => keywords.any(l.contains);

    // Hindari keyword 'light' polos: label seperti "Daylight"/"Sunlight"
    // sering muncul di foto outdoor dan akan salah dipetakan ke lampu.
    if (has(['street light', 'streetlight', 'lamp', 'lantern', 'lighting'])) {
      return ReportCategory.lamp;
    }
    if (has(['waste', 'garbage', 'trash', 'litter', 'junk', 'pollution',
      'plastic', 'debris'])) {
      return ReportCategory.trash;
    }
    if (has(['drain', 'sewer', 'canal', 'ditch', 'gutter', 'flood', 'water'])) {
      return ReportCategory.drain;
    }
    if (has(['park', 'garden', 'lawn', 'grass', 'tree', 'plant', 'flower',
      'vegetation', 'leaf', 'forest'])) {
      return ReportCategory.park;
    }
    if (has(['road', 'asphalt', 'street', 'highway', 'lane', 'sidewalk',
      'pavement', 'traffic', 'infrastructure'])) {
      return ReportCategory.road;
    }
    return null;
  }

  /// Ambil pesan error yang berguna. Untuk error HTTP dari Gemini, body-nya
  /// berisi `{"error":{"status":"...","message":"..."}}` yang menjelaskan
  /// persis penyebabnya (key invalid, API belum di-enable, model salah, kuota).
  String _errorMessage(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is Map) {
        final err = data['error'] as Map;
        final status = err['status'] ?? err['code'] ?? '';
        final message = err['message'] ?? '';
        return '$status: $message'.trim();
      }
      final code = e.response?.statusCode;
      return code != null ? 'HTTP $code' : (e.message ?? e.toString());
    }
    return e.toString();
  }

  Future<AiPhotoVerification> verifyCompletionPhoto({
    required String imagePath,
    required ReportCategory category,
  }) async {
    if (!AppConfig.isGeminiConfigured) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return const AiPhotoVerification(
        matches: true,
        reason: 'Verifikasi AI dilewati (mode demo).',
        fromStub: true,
      );
    }

    try {
      final bytes = await File(imagePath).readAsBytes();
      final response = await _dio.post(
        '$_endpoint?key=${AppConfig.geminiApiKey}',
        data: {
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'Foto ini diklaim sebagai bukti SELESAINYA perbaikan '
                      'kategori "${category.label}". Apakah foto ini masuk akal '
                      'sebagai kondisi setelah perbaikan? Jawab HANYA JSON: '
                      '{"matches":true/false,"reason":"..."}',
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Encode(bytes),
                  },
                },
              ],
            },
          ],
          'generationConfig': {'temperature': 0},
        },
      );

      final text =
          response.data['candidates'][0]['content']['parts'][0]['text']
              as String;
      final json =
          jsonDecode(
                text.replaceAll('```json', '').replaceAll('```', '').trim(),
              )
              as Map<String, dynamic>;
      return AiPhotoVerification(
        matches: (json['matches'] as bool?) ?? true,
        reason: (json['reason'] as String?) ?? '',
      );
    } catch (e) {
      final reason = _errorMessage(e);
      debugPrint('AiService.verifyCompletionPhoto gagal: $reason');
      return AiPhotoVerification(
        matches: true,
        reason: 'Verifikasi AI gagal dihubungi, dilewati. ($reason)',
        fromStub: true,
      );
    }
  }
}
