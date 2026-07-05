import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/formatters.dart';
import 'data/services/notification_service.dart';
import 'data/services/supabase_service.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Format tanggal & waktu relatif berbahasa Indonesia.
  await initializeDateFormatting('id_ID');
  Intl.defaultLocale = 'id_ID';
  Formatters.init();

  // Supabase hanya diinisialisasi bila kredensial tersedia;
  // tanpa kredensial aplikasi berjalan dalam mode demo (lihat AppConfig).
  if (!AppConfig.isDemoMode) {
    await SupabaseService.init();
  }

  // Stub FCM (fase 9) - notifikasi in-app sudah berjalan tanpa ini.
  await NotificationService.instance.init();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const LaporinAjaApp(),
    ),
  );
}

class LaporinAjaApp extends ConsumerWidget {
  const LaporinAjaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'LaporinAja',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
