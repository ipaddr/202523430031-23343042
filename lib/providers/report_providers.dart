import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/image_compressor.dart';
import '../data/models/rating_model.dart';
import '../data/models/report_model.dart';
import '../data/services/ai_service.dart';
import '../data/services/location_service.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

// ── Stream data laporan (realtime) ──

final allReportsProvider = StreamProvider<List<Report>>(
  (ref) => ref.watch(reportRepositoryProvider).watchAllReports(),
);

final myReportsProvider = StreamProvider<List<Report>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(reportRepositoryProvider).watchMyReports(user.id);
});

final reportDetailProvider = StreamProvider.family<Report?, String>(
  (ref, id) => ref.watch(reportRepositoryProvider).watchReport(id),
);

final reportTimelineProvider =
    StreamProvider.family<List<TimelineEntry>, String>(
      (ref, id) => ref.watch(reportRepositoryProvider).watchTimeline(id),
    );

// ── Rating hasil perbaikan ──

/// Rating sebuah laporan (autoDispose agar selalu segar tiap layar dibuka).
final reportRatingsProvider = FutureProvider.autoDispose
    .family<List<ReportRating>, String>(
      (ref, reportId) =>
          ref.watch(reportRepositoryProvider).fetchRatings(reportId),
    );

// ── Filter UI sederhana ──

/// Kategori aktif di beranda/peta (null = semua).
final homeCategoryFilterProvider = StateProvider<ReportCategory?>(
  (ref) => null,
);

/// Tab filter "Laporan Saya": 0 semua, 1 proses, 2 selesai.
final myReportsFilterProvider = StateProvider<int>((ref) => 0);

// ── Upvote (optimistic) ──

class UpvoteController extends StateNotifier<Set<String>> {
  UpvoteController(this._ref) : super({}) {
    _load();
  }

  final Ref _ref;

  Future<void> _load() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    final ids = await _ref
        .read(reportRepositoryProvider)
        .upvotedReportIds(user.id);
    if (mounted) state = ids;
  }

  Future<void> toggle(String reportId) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    // Optimistic update.
    final wasUpvoted = state.contains(reportId);
    state = wasUpvoted
        ? (Set.of(state)..remove(reportId))
        : (Set.of(state)..add(reportId));
    try {
      await _ref.read(reportRepositoryProvider).toggleUpvote(reportId, user.id);
    } catch (_) {
      // Kembalikan jika gagal.
      state = wasUpvoted
          ? (Set.of(state)..add(reportId))
          : (Set.of(state)..remove(reportId));
    }
  }
}

final upvoteControllerProvider =
    StateNotifierProvider<UpvoteController, Set<String>>((ref) {
      // Reset saat user berganti.
      ref.watch(currentUserProvider);
      return UpvoteController(ref);
    });

// ── Form buat laporan (3 langkah) ──

class CreateReportState {
  const CreateReportState({
    this.step = 0,
    this.imagePaths = const [],
    this.category,
    this.aiSuggestion,
    this.aiLoading = false,
    this.description = '',
    this.address,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.locating = false,
    this.locationError,
    this.urgency = Urgency.medium,
    this.isAnonymous = false,
    this.submitting = false,
    this.errorMessage,
    this.submittedReport,
    this.savedOffline = false,
  });

  final int step;
  final List<String> imagePaths;
  final ReportCategory? category;
  final AiClassification? aiSuggestion;
  final bool aiLoading;
  final String description;
  final String? address;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool locating;
  final String? locationError;
  final Urgency urgency;
  final bool isAnonymous;
  final bool submitting;
  final String? errorMessage;
  final Report? submittedReport;
  final bool savedOffline;

  bool get hasLocation => latitude != null && longitude != null;

  CreateReportState copyWith({
    int? step,
    List<String>? imagePaths,
    ReportCategory? category,
    AiClassification? aiSuggestion,
    bool? aiLoading,
    String? description,
    String? address,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    bool? locating,
    String? locationError,
    bool clearLocationError = false,
    Urgency? urgency,
    bool? isAnonymous,
    bool? submitting,
    String? errorMessage,
    bool clearError = false,
    Report? submittedReport,
    bool? savedOffline,
  }) {
    return CreateReportState(
      step: step ?? this.step,
      imagePaths: imagePaths ?? this.imagePaths,
      category: category ?? this.category,
      aiSuggestion: aiSuggestion ?? this.aiSuggestion,
      aiLoading: aiLoading ?? this.aiLoading,
      description: description ?? this.description,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      locating: locating ?? this.locating,
      locationError: clearLocationError
          ? null
          : (locationError ?? this.locationError),
      urgency: urgency ?? this.urgency,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      submitting: submitting ?? this.submitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      submittedReport: submittedReport ?? this.submittedReport,
      savedOffline: savedOffline ?? this.savedOffline,
    );
  }
}

class CreateReportController extends StateNotifier<CreateReportState> {
  CreateReportController(this._ref) : super(const CreateReportState());

  final Ref _ref;

  Future<void> pickImage(ImageSource source) async {
    final file = await ImageCompressor.pick(source);
    if (file == null) return;
    state = state.copyWith(
      imagePaths: [...state.imagePaths, file.path],
      clearError: true,
    );
    // Klasifikasi AI pada foto pertama.
    if (state.imagePaths.length == 1) {
      state = state.copyWith(aiLoading: true);
      final result = await _ref
          .read(aiServiceProvider)
          .classifyReportImage(file.path);
      if (!mounted) return;
      state = state.copyWith(
        aiLoading: false,
        aiSuggestion: result,
        // Auto-isi hanya jika user belum memilih & AI yakin.
        category: state.category ?? (result.fromStub ? null : result.category),
      );
    }
  }

  void removeImage(String path) {
    state = state.copyWith(
      imagePaths: state.imagePaths.where((p) => p != path).toList(),
    );
  }

  void setCategory(ReportCategory category) {
    state = state.copyWith(category: category, clearError: true);
  }

  Future<void> detectLocation() async {
    state = state.copyWith(locating: true, clearLocationError: true);
    try {
      final pos = await _ref.read(locationServiceProvider).currentPosition();
      if (!mounted) return;
      state = state.copyWith(
        locating: false,
        latitude: pos.latitude,
        longitude: pos.longitude,
        address: pos.address,
        accuracyMeters: pos.accuracyMeters,
        clearLocationError: true,
      );
    } on LocationException catch (e) {
      if (!mounted) return;
      state = state.copyWith(locating: false, locationError: e.message);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        locating: false,
        locationError: 'GPS gagal mendeteksi lokasi. Coba lagi.',
      );
    }
  }

  /// Pakai titik default bila GPS tidak tersedia (emulator/demo).
  void useFallbackLocation() {
    final pos = _ref.read(locationServiceProvider).fallbackPosition();
    state = state.copyWith(
      latitude: pos.latitude,
      longitude: pos.longitude,
      address: pos.address,
      clearLocationError: true,
    );
  }

  void setDescription(String value) =>
      state = state.copyWith(description: value, clearError: true);

  void setAddress(String value) => state = state.copyWith(address: value);

  void setUrgency(Urgency value) => state = state.copyWith(urgency: value);

  void setAnonymous(bool value) => state = state.copyWith(isAnonymous: value);

  /// Validasi per langkah; return pesan error atau null jika lolos.
  String? validateStep() {
    switch (state.step) {
      case 0:
        if (state.imagePaths.isEmpty) {
          return 'Tambahkan minimal satu foto kerusakan.';
        }
        if (state.category == null) return 'Pilih kategori laporan.';
        return null;
      case 1:
        if (!state.hasLocation) {
          return 'Deteksi lokasi dulu agar petugas mudah menemukan titiknya.';
        }
        if (state.description.trim().length < 10) {
          return 'Tulis deskripsi singkat (minimal 10 karakter).';
        }
        return null;
      default:
        return null;
    }
  }

  bool next() {
    final error = validateStep();
    if (error != null) {
      state = state.copyWith(errorMessage: error);
      return false;
    }
    if (state.step < 2) {
      state = state.copyWith(step: state.step + 1, clearError: true);
    }
    return true;
  }

  void back() {
    if (state.step > 0) {
      state = state.copyWith(step: state.step - 1, clearError: true);
    }
  }

  CreateReportInput _buildInput() => CreateReportInput(
    category: state.category!,
    description: state.description.trim(),
    address: state.address ?? 'Lokasi tanpa alamat',
    latitude: state.latitude!,
    longitude: state.longitude!,
    urgency: state.urgency,
    isAnonymous: state.isAnonymous,
    imagePaths: state.imagePaths,
  );

  Future<void> submit() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    state = state.copyWith(submitting: true, clearError: true);

    final online = _ref.read(connectivityProvider).valueOrNull ?? true;
    if (!online) {
      await _ref.read(offlineQueueProvider).enqueue(_buildInput().toJson());
      state = state.copyWith(submitting: false, savedOffline: true);
      return;
    }

    try {
      final report = await _ref
          .read(reportRepositoryProvider)
          .createReport(user, _buildInput());
      state = state.copyWith(submitting: false, submittedReport: report);
    } catch (e) {
      // Gagal kirim (mis. koneksi putus di tengah) -> simpan ke antrian.
      await _ref.read(offlineQueueProvider).enqueue(_buildInput().toJson());
      state = state.copyWith(submitting: false, savedOffline: true);
    }
  }
}

final createReportControllerProvider =
    StateNotifierProvider.autoDispose<
      CreateReportController,
      CreateReportState
    >((ref) => CreateReportController(ref));

// ── Sinkronisasi antrian offline ──

/// Memantau koneksi; saat kembali online, kirim laporan yang tertunda.
/// State = jumlah laporan yang masih menunggu di antrian.
class OfflineSyncController extends StateNotifier<int> {
  OfflineSyncController(this._ref) : super(0) {
    state = _ref.read(offlineQueueProvider).length;
    _sub = _ref.listen<AsyncValue<bool>>(connectivityProvider, (prev, next) {
      if (next.valueOrNull == true) flush();
    });
  }

  final Ref _ref;
  ProviderSubscription<AsyncValue<bool>>? _sub;
  bool _flushing = false;

  Future<void> flush() async {
    if (_flushing) return;
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    final queue = _ref.read(offlineQueueProvider);
    final items = queue.pending();
    if (items.isEmpty) return;

    _flushing = true;
    final remaining = <Map<String, dynamic>>[];
    for (final item in items) {
      try {
        await _ref
            .read(reportRepositoryProvider)
            .createReport(user, CreateReportInput.fromJson(item));
      } catch (_) {
        remaining.add(item);
      }
    }
    await queue.replaceAll(remaining);
    if (mounted) state = remaining.length;
    _flushing = false;
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }
}

final offlineSyncProvider = StateNotifierProvider<OfflineSyncController, int>(
  (ref) => OfflineSyncController(ref),
);
