import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../data/models/user_model.dart';
import '../data/services/repositories.dart';
import 'app_providers.dart';

/// State auth global: loading saat restore sesi, lalu AppUser?/null.
class AuthController extends StateNotifier<AsyncValue<AppUser?>> {
  AuthController(this._repo) : super(const AsyncValue.loading()) {
    _init();
  }

  final AuthRepository _repo;
  StreamSubscription<AppUser?>? _sub;

  Future<void> _init() async {
    try {
      final user = await _repo.restoreSession();
      if (mounted) state = AsyncValue.data(user);
    } catch (_) {
      if (mounted) state = const AsyncValue.data(null);
    }
    _sub = _repo.watchAuth().listen((user) {
      if (mounted) state = AsyncValue.data(user);
    });
  }

  Future<AppUser> signIn({
    required String identifier,
    required String password,
  }) async {
    final user = await _repo.signIn(identifier: identifier, password: password);
    state = AsyncValue.data(user);
    return user;
  }

  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final user = await _repo.register(
      name: name,
      phone: phone,
      password: password,
    );
    state = AsyncValue.data(user);
    return user;
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncValue.data(null);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<AppUser?>>(
      (ref) => AuthController(ref.watch(authRepositoryProvider)),
    );

/// User aktif; null jika belum login / masih loading.
final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authControllerProvider).valueOrNull,
);

final currentRoleProvider = Provider<UserRole?>(
  (ref) => ref.watch(currentUserProvider)?.role,
);

/// Penanda onboarding sudah pernah dilihat.
final onboardingDoneProvider = StateProvider<bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getBool(AppConstants.prefOnboardingDone) ?? false;
});
