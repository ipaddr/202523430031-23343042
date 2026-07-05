import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/onboarding_screen.dart';
import '../../presentation/screens/auth/splash_screen.dart';
import '../../presentation/screens/admin/admin_shell.dart';
import '../../presentation/screens/admin/dashboard_screen.dart';
import '../../presentation/screens/admin/heatmap_screen.dart';
import '../../presentation/screens/admin/manage_reports_screen.dart';
import '../../presentation/screens/admin/profile_screen.dart';
import '../../presentation/screens/admin/report_detail_admin_screen.dart';
import '../../presentation/screens/admin/verify_completed_screen.dart';
import '../../presentation/screens/common/notifications_screen.dart';
import '../../presentation/screens/petugas/complete_task_screen.dart';
import '../../presentation/screens/petugas/escalation_screen.dart';
import '../../presentation/screens/petugas/petugas_shell.dart';
import '../../presentation/screens/petugas/profile_screen.dart';
import '../../presentation/screens/petugas/task_detail_screen.dart';
import '../../presentation/screens/petugas/task_history_screen.dart';
import '../../presentation/screens/petugas/task_list_screen.dart';
import '../../presentation/screens/warga/create_report/create_report_flow.dart';
import '../../presentation/screens/warga/home_screen.dart';
import '../../presentation/screens/warga/map_screen.dart';
import '../../presentation/screens/warga/my_reports_screen.dart';
import '../../presentation/screens/warga/profile_screen.dart';
import '../../presentation/screens/warga/report_detail_screen.dart';
import '../../presentation/screens/warga/warga_shell.dart';
import '../../providers/auth_providers.dart';
import '../constants/app_constants.dart';

/// Router utama dengan redirect berbasis role:
/// warga -> /warga/*, petugas -> /petugas/*, admin -> /admin/*.
final routerProvider = Provider<GoRouter>((ref) {
  // Ping listenable saat auth/onboarding berubah agar redirect dievaluasi ulang.
  final refreshNotifier = ValueNotifier(0);
  ref.listen(authControllerProvider, (_, _) => refreshNotifier.value++);
  ref.listen(onboardingDoneProvider, (_, _) => refreshNotifier.value++);
  ref.onDispose(refreshNotifier.dispose);

  String homeOf(UserRole role) => switch (role) {
    UserRole.warga => '/warga/home',
    UserRole.petugas => '/petugas/tasks',
    UserRole.admin => '/admin/dashboard',
  };

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final onboardingDone = ref.read(onboardingDoneProvider);
      final loc = state.matchedLocation;

      if (auth.isLoading) return loc == '/splash' ? null : '/splash';

      final user = auth.valueOrNull;
      if (user == null) {
        if (!onboardingDone) {
          return loc == '/onboarding' ? null : '/onboarding';
        }
        return (loc == '/login' || loc == '/onboarding') ? null : '/login';
      }

      final base = homeOf(user.role).split('/')[1]; // warga|petugas|admin
      final allowed =
          loc.startsWith('/$base') || loc.startsWith('/notifications');
      return allowed ? null : homeOf(user.role);
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),

      // ── Shell WARGA ──
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => WargaShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/warga/home',
                builder: (_, _) => const WargaHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/warga/map',
                builder: (_, _) => const WargaMapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/warga/reports',
                builder: (_, _) => const MyReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/warga/profile',
                builder: (_, _) => const WargaProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/warga/create-report',
        builder: (_, _) => const CreateReportFlow(),
      ),
      GoRoute(
        path: '/warga/report/:id',
        builder: (_, state) =>
            ReportDetailScreen(reportId: state.pathParameters['id']!),
      ),

      // ── Shell PETUGAS ──
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => PetugasShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/petugas/tasks',
                builder: (_, _) => const TaskListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/petugas/history',
                builder: (_, _) => const TaskHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/petugas/profile',
                builder: (_, _) => const PetugasProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/petugas/task/:id',
        builder: (_, state) =>
            TaskDetailScreen(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/petugas/task/:id/complete',
        builder: (_, state) =>
            CompleteTaskScreen(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/petugas/task/:id/escalate',
        builder: (_, state) =>
            EscalationScreen(taskId: state.pathParameters['id']!),
      ),

      // ── Shell ADMIN ──
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AdminShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/dashboard',
                builder: (_, _) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/reports',
                builder: (_, _) => const ManageReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/verify',
                builder: (_, _) => const VerifyCompletedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/heatmap',
                builder: (_, _) => const HeatmapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/profile',
                builder: (_, _) => const AdminProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/report/:id',
        builder: (_, state) =>
            ReportDetailAdminScreen(reportId: state.pathParameters['id']!),
      ),
    ],
  );
});
