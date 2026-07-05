import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/notification_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/notification_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/section_header.dart';

/// Pusat notifikasi in-app - dipakai semua role.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Tandai terbaca saat layar dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(currentUserProvider);
      if (user != null) {
        ref.read(notificationRepositoryProvider).markAllRead(user.id);
      }
    });
  }

  void _open(AppNotification notification) {
    final role = ref.read(currentRoleProvider);
    if (role == null) return;
    switch (role) {
      case UserRole.warga:
        if (notification.reportId != null) {
          context.push('/warga/report/${notification.reportId}');
        }
      case UserRole.petugas:
        if (notification.taskId != null) {
          context.push('/petugas/task/${notification.taskId}');
        }
      case UserRole.admin:
        if (notification.reportId != null) {
          context.push('/admin/report/${notification.reportId}');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: AsyncValueView(
        value: notifications,
        builder: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none,
              title: 'Belum ada notifikasi',
              message:
                  'Semua kabar tentang laporan dan tugasmu akan muncul di sini.',
            );
          }

          final now = DateTime.now();
          final today = items
              .where((n) => now.difference(n.createdAt).inHours < 24)
              .toList();
          final earlier = items
              .where((n) => now.difference(n.createdAt).inHours >= 24)
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              if (today.isNotEmpty) ...[
                const SectionLabel(label: 'Hari ini'),
                const SizedBox(height: 10),
                for (final n in today)
                  _NotificationTile(n, onTap: () => _open(n)),
                const SizedBox(height: 16),
              ],
              if (earlier.isNotEmpty) ...[
                const SectionLabel(label: 'Sebelumnya'),
                const SizedBox(height: 10),
                for (final n in earlier)
                  _NotificationTile(n, onTap: () => _open(n)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile(this.notification, {required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  (IconData, Color, Color) get _style => switch (notification.type) {
    'task_assigned' => (
      Icons.assignment_ind_outlined,
      const Color(0xFF2F6AA8),
      AppColors.infoLight,
    ),
    'task_progress' => (
      Icons.autorenew,
      AppColors.warning,
      AppColors.warningLight,
    ),
    'needs_confirmation' => (
      Icons.done_all,
      AppColors.purple,
      AppColors.purpleLight,
    ),
    'escalation' => (
      Icons.report_problem_outlined,
      AppColors.danger,
      AppColors.dangerLight,
    ),
    'review' => (
      Icons.fact_check_outlined,
      AppColors.purple,
      AppColors.purpleLight,
    ),
    'upvote' => (
      Icons.arrow_upward,
      AppColors.textSecondary,
      const Color(0xFFF1EFE8),
    ),
    _ => (
      Icons.verified_outlined,
      AppColors.primaryDark,
      AppColors.primaryLight,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = _style;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: notification.isRead
            ? AppColors.surface
            : const Color(0xFFF0F7F3),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.softBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 19),
                    ),
                    if (!notification.isRead)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.relative(notification.createdAt),
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
