import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/stat_card.dart';
import '../../widgets/task/task_card.dart';

/// Riwayat tugas selesai + skor kinerja pribadi petugas.
class TaskHistoryScreen extends ConsumerWidget {
  const TaskHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final tasksAsync = ref.watch(myTasksProvider);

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
                const Text(
                  'Riwayat & Kinerja',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        icon: Icons.task_alt,
                        value: '${user?.taskCompletedCount ?? 0}',
                        label: 'Tugas selesai',
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        icon: Icons.speed,
                        value: user?.taskAvgDurationHours != null
                            ? '${user!.taskAvgDurationHours!.toStringAsFixed(1)} jam'
                            : '-',
                        label: 'Rata-rata durasi',
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: tasksAsync,
              builder: (tasks) {
                final done = tasks
                    .where((t) => t.status == TaskStatus.done)
                    .toList();

                if (done.isEmpty) {
                  return const EmptyState(
                    icon: Icons.history,
                    title: 'Belum ada riwayat',
                    message:
                        'Tugas yang sudah terverifikasi selesai akan tercatat di sini.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: done.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final task = done[index];
                    return TaskCard(
                      task: task,
                      onTap: () => context.push('/petugas/task/${task.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
