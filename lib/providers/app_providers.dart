import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/utils/offline_queue.dart';
import '../data/services/ai_service.dart';
import '../data/services/demo/demo_repositories.dart';
import '../data/services/location_service.dart';
import '../data/services/repositories.dart';
import '../data/services/supabase_service.dart';
import '../data/services/task_service.dart';

/// Di-override dengan instance asli di main().
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override di main()'),
);

// ── Pemilihan backend: demo (tanpa kredensial) vs Supabase ──

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.isDemoMode) {
    return DemoAuthRepository(ref.watch(sharedPreferencesProvider));
  }
  return SupabaseAuthRepository();
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  if (AppConfig.isDemoMode) return DemoReportRepository();
  return SupabaseReportRepository();
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  if (AppConfig.isDemoMode) return DemoTaskRepository();
  return SupabaseTaskRepository();
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (AppConfig.isDemoMode) return DemoNotificationRepository();
  return SupabaseNotificationRepository();
});

// ── Services ──

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final aiServiceProvider = Provider<AiService>((ref) => AiService());

final offlineQueueProvider = Provider<OfflineQueue>(
  (ref) => OfflineQueue(ref.watch(sharedPreferencesProvider)),
);

/// true saat perangkat punya jalur koneksi (wifi/seluler/ethernet).
final connectivityProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final initial = await connectivity.checkConnectivity();
  yield !initial.contains(ConnectivityResult.none);
  await for (final results in connectivity.onConnectivityChanged) {
    yield !results.contains(ConnectivityResult.none);
  }
});
