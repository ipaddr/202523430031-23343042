import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/gps_verification.dart';
import '../core/utils/image_compressor.dart';
import '../data/models/escalation_model.dart';
import '../data/models/report_model.dart';
import '../data/models/review_model.dart';
import '../data/models/task_model.dart';
import '../data/models/task_photo_model.dart';
import '../data/services/repositories.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

// ── Stream data tugas ──

final myTasksProvider = StreamProvider<List<FieldTask>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(taskRepositoryProvider).watchTasksForPetugas(user.id);
});

/// Tab filter daftar tugas: 0 baru, 1 dikerjakan, 2 selesai.
final taskFilterProvider = StateProvider<int>((ref) => 0);

final taskDetailProvider = StreamProvider.family<FieldTask?, String>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchTask(id),
);

final taskTimelineProvider = StreamProvider.family<List<TimelineEntry>, String>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchTaskTimeline(id),
);

// autoDispose penting: tanpa ini hasil fetch pertama di-cache sepanjang sesi
// aplikasi (termasuk lintas logout/login), sehingga mis. review konfirmasi
// warga yang baru masuk tidak terlihat oleh admin.
final taskPhotosProvider = FutureProvider.autoDispose
    .family<List<TaskPhoto>, String>(
      (ref, id) => ref.watch(taskRepositoryProvider).fetchTaskPhotos(id),
    );

final taskEscalationsProvider = FutureProvider.autoDispose
    .family<List<TaskEscalation>, String>(
      (ref, id) => ref.watch(taskRepositoryProvider).fetchEscalations(id),
    );

final taskReviewsProvider = FutureProvider.autoDispose
    .family<List<TaskReview>, String>(
      (ref, id) => ref.watch(taskRepositoryProvider).fetchReviews(id),
    );

/// Task untuk sebuah laporan (dipakai warga saat konfirmasi & admin verifikasi).
final taskForReportProvider = FutureProvider.autoDispose
    .family<FieldTask?, String>((ref, reportId) {
      // Ikut refresh ketika ada perubahan tugas.
      ref.watch(myTasksProvider);
      return ref.watch(taskRepositoryProvider).taskForReport(reportId);
    });

// ── Form selesaikan tugas (dual foto + verifikasi GPS) ──

class CompleteTaskState {
  const CompleteTaskState({
    this.beforePath,
    this.afterPath,
    this.submitting = false,
    this.errorMessage,
    this.gpsResult,
    this.aiNote,
    this.success = false,
    this.simulateAtLocation = true,
  });

  final String? beforePath;
  final String? afterPath;
  final bool submitting;
  final String? errorMessage;
  final GpsVerificationResult? gpsResult;
  final String? aiNote;
  final bool success;

  /// Kontrol simulasi GPS (aktif saat [AppConfig.isGpsSimAvailable]):
  /// `true`  -> anggap petugas TEPAT di titik laporan (verifikasi lulus).
  /// `false` -> anggap petugas JAUH dari titik laporan (verifikasi gagal).
  /// Berguna menguji kedua kondisi di emulator yang tak punya GPS asli.
  final bool simulateAtLocation;

  bool get bothPhotosReady => beforePath != null && afterPath != null;

  CompleteTaskState copyWith({
    String? beforePath,
    String? afterPath,
    bool? submitting,
    String? errorMessage,
    bool clearError = false,
    GpsVerificationResult? gpsResult,
    String? aiNote,
    bool? success,
    bool? simulateAtLocation,
  }) {
    return CompleteTaskState(
      beforePath: beforePath ?? this.beforePath,
      afterPath: afterPath ?? this.afterPath,
      submitting: submitting ?? this.submitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      gpsResult: gpsResult ?? this.gpsResult,
      aiNote: aiNote ?? this.aiNote,
      success: success ?? this.success,
      simulateAtLocation: simulateAtLocation ?? this.simulateAtLocation,
    );
  }
}

class CompleteTaskController extends StateNotifier<CompleteTaskState> {
  CompleteTaskController(this._ref) : super(const CompleteTaskState());

  final Ref _ref;

  Future<void> pickPhoto({
    required bool isBefore,
    required ImageSource source,
  }) async {
    final file = await ImageCompressor.pick(source);
    if (file == null) return;
    state = isBefore
        ? state.copyWith(beforePath: file.path, clearError: true)
        : state.copyWith(afterPath: file.path, clearError: true);
  }

  void toggleSimulate(bool value) =>
      state = state.copyWith(simulateAtLocation: value);

  Future<void> submit(FieldTask task) async {
    final report = task.report;
    if (report == null) return;
    if (!state.bothPhotosReady) {
      state = state.copyWith(
        errorMessage: 'Unggah foto sebelum dan sesudah terlebih dahulu.',
      );
      return;
    }

    state = state.copyWith(submitting: true, clearError: true);

    // 1. Verifikasi GPS: posisi sekarang vs titik laporan.
    GpsVerificationResult gps;
    try {
      double lat;
      double lng;
      if (AppConfig.isGpsSimAvailable) {
        if (state.simulateAtLocation) {
          lat = report.latitude + .0001; // ~12 m dari titik → lulus
          lng = report.longitude;
        } else {
          lat = report.latitude + .02; // ~2,2 km dari titik → gagal
          lng = report.longitude;
        }
      } else {
        final pos = await _ref.read(locationServiceProvider).currentPosition();
        lat = pos.latitude;
        lng = pos.longitude;
      }
      gps = GpsVerification.verify(
        reportLatitude: report.latitude,
        reportLongitude: report.longitude,
        currentLatitude: lat,
        currentLongitude: lng,
      );
    } catch (e) {
      state = state.copyWith(
        submitting: false,
        errorMessage:
            'Gagal membaca GPS: $e\nAktifkan lokasi untuk verifikasi posisi.',
      );
      return;
    }

    state = state.copyWith(gpsResult: gps);
    if (!gps.verified) {
      state = state.copyWith(
        submitting: false,
        errorMessage:
            'Kamu berada ${gps.distanceMeters.round()} m dari titik laporan '
            '(maksimal ${AppConstants.gpsVerificationRadiusMeters.round()} m). '
            'Pindah lebih dekat ke lokasi lalu coba lagi.',
      );
      return;
    }

    // 2. Verifikasi visual AI pada foto "sesudah".
    final ai = await _ref
        .read(aiServiceProvider)
        .verifyCompletionPhoto(
          imagePath: state.afterPath!,
          category: report.category,
        );
    state = state.copyWith(aiNote: ai.reason);
    if (!ai.matches) {
      state = state.copyWith(
        submitting: false,
        errorMessage:
            'AI menilai foto sesudah tidak sesuai kategori laporan: ${ai.reason}',
      );
      return;
    }

    // 3. Kirim.
    try {
      await _ref
          .read(taskRepositoryProvider)
          .completeTask(
            task: task,
            before: TaskPhotoUpload(
              localPath: state.beforePath!,
              type: 'before',
              gpsLatitude: gps.latitude,
              gpsLongitude: gps.longitude,
              gpsVerified: gps.verified,
              distanceMeters: gps.distanceMeters,
            ),
            after: TaskPhotoUpload(
              localPath: state.afterPath!,
              type: 'after',
              gpsLatitude: gps.latitude,
              gpsLongitude: gps.longitude,
              gpsVerified: gps.verified,
              distanceMeters: gps.distanceMeters,
            ),
          );
      state = state.copyWith(submitting: false, success: true);
    } catch (e) {
      state = state.copyWith(
        submitting: false,
        errorMessage: 'Gagal mengirim hasil: $e',
      );
    }
  }
}

final completeTaskControllerProvider =
    StateNotifierProvider.autoDispose<
      CompleteTaskController,
      CompleteTaskState
    >((ref) => CompleteTaskController(ref));
