import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/notification_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/tabs.dart';
import '../../widgets/task/task_card.dart';

/// Daftar tugas petugas dengan filter Baru / Dikerjakan / Selesai.
class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final tasksAsync = ref.watch(myTasksProvider);
    final filter = ref.watch(taskFilterProvider);
    final unread = ref.watch(unreadNotificationCountProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${user?.name.split(' ').first ?? 'Petugas'}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.dinasName ?? 'Petugas lapangan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.softBorder),
                            minimumSize: const Size(44, 44),
                          ),
                          onPressed: () => context.push('/notifications'),
                          icon: const Icon(Icons.notifications_none),
                        ),
                        if (unread > 0)
                          Positioned(
                            right: 6,
                            top: 6,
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
                  ],
                ),
                const SizedBox(height: 14),
                Builder(
                  builder: (context) {
                    final tasks = tasksAsync.valueOrNull ?? const [];
                    final newCount = tasks
                        .where((t) => t.status == TaskStatus.assigned)
                        .length;
                    final workingCount = tasks
                        .where(
                          (t) =>
                              t.status == TaskStatus.inProgress ||
                              t.status == TaskStatus.blocked ||
                              t.status == TaskStatus.pendingReview,
                        )
                        .length;
                    final doneCount = tasks
                        .where((t) => t.status == TaskStatus.done)
                        .length;
                    return Row(
                      children: [
                        FilterTab(
                          label: 'Baru',
                          count: '$newCount',
                          selected: filter == 0,
                          onTap: () =>
                              ref.read(taskFilterProvider.notifier).state = 0,
                        ),
                        const SizedBox(width: 7),
                        FilterTab(
                          label: 'Dikerjakan',
                          count: '$workingCount',
                          selected: filter == 1,
                          onTap: () =>
                              ref.read(taskFilterProvider.notifier).state = 1,
                        ),
                        const SizedBox(width: 7),
                        FilterTab(
                          label: 'Selesai',
                          count: '$doneCount',
                          selected: filter == 2,
                          onTap: () =>
                              ref.read(taskFilterProvider.notifier).state = 2,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: tasksAsync,
              builder: (tasks) {
                final filtered = switch (filter) {
                  0 =>
                    tasks
                        .where((t) => t.status == TaskStatus.assigned)
                        .toList(),
                  1 =>
                    tasks
                        .where(
                          (t) =>
                              t.status == TaskStatus.inProgress ||
                              t.status == TaskStatus.blocked ||
                              t.status == TaskStatus.pendingReview,
                        )
                        .toList(),
                  _ => tasks.where((t) => t.status == TaskStatus.done).toList(),
                };

                // Tugas aktif diurutkan dari deadline SLA terdekat
                // agar yang mendesak selalu di atas.
                if (filter != 2) {
                  filtered.sort((a, b) {
                    if (a.slaDeadline == null) return 1;
                    if (b.slaDeadline == null) return -1;
                    return a.slaDeadline!.compareTo(b.slaDeadline!);
                  });
                }

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.task_alt,
                    title: 'Tidak ada tugas',
                    message: 'Tugas baru dari admin dinas akan muncul di sini.',
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(myTasksProvider);
                    await Future<void>.delayed(
                      const Duration(milliseconds: 400),
                    );
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = filtered[index];
                      return TaskCard(
                        task: task,
                        onTap: () => context.push('/petugas/task/${task.id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
