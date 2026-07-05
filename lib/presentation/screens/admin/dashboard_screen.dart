import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/notification_providers.dart';
import '../../../providers/report_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/stat_card.dart';
import '../../widgets/report/report_card.dart';

/// Dashboard admin dinas: statistik, performa kategori (list bar),
/// dan laporan prioritas tinggi.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final stats = ref.watch(adminStatsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(allReportsProvider);
          ref.invalidate(allTasksProvider);
          await Future<void>.delayed(const Duration(milliseconds: 400));
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${user?.name.split(' ').first ?? 'Admin'}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.dinasName ?? 'Admin dinas',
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
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.inbox_outlined,
                    value: '${stats.totalReports}',
                    label: 'Total masuk',
                    color: AppColors.primary,
                    onTap: () => context.go('/admin/reports'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.autorenew,
                    value: '${stats.activeReports}',
                    label: 'Diproses',
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.fact_check_outlined,
                    value: '${stats.pendingReviewCount}',
                    label: 'Tunggu verifikasi',
                    color: AppColors.purple,
                    onTap: () => context.go('/admin/verify'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    icon: Icons.speed,
                    value: stats.avgResponseHours != null
                        ? '${stats.avgResponseHours!.toStringAsFixed(1)} jam'
                        : '-',
                    label: 'Rata-rata respons',
                    color: const Color(0xFF3E7BC0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Performa per kategori'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.softBorder),
              ),
              child: stats.categoryPerformance.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'Belum ada data laporan.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (final perf in stats.categoryPerformance) ...[
                          Row(
                            children: [
                              Icon(
                                perf.category.icon,
                                size: 16,
                                color: perf.category.color,
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 88,
                                child: Text(
                                  perf.category.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: perf.ratio,
                                    minHeight: 8,
                                    backgroundColor: AppColors.skeleton,
                                    color: perf.category.color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${perf.done}/${perf.total}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          if (perf != stats.categoryPerformance.last)
                            const SizedBox(height: 12),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Prioritas tinggi',
              trailing: TextButton(
                onPressed: () => context.go('/admin/reports'),
                child: const Text('Kelola semua'),
              ),
            ),
            const SizedBox(height: 10),
            if (stats.highPriority.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: AppColors.primaryDark,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tidak ada laporan urgensi tinggi yang menunggu. Kerja bagus!',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final report in stats.highPriority.take(5)) ...[
                ReportCard(
                  report: report,
                  onTap: () => context.push('/admin/report/${report.id}'),
                ),
                const SizedBox(height: 10),
              ],
            const _OpenEscalationsSection(),
          ],
        ),
      ),
    );
  }
}

/// Tugas terkendala (blocked) yang butuh perhatian admin.
class _OpenEscalationsSection extends ConsumerWidget {
  const _OpenEscalationsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(allTasksProvider).valueOrNull ?? const [];
    final blocked = tasks.where((t) => t.status == TaskStatus.blocked).toList();
    if (blocked.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const SectionHeader(title: 'Kendala terbuka'),
        const SizedBox(height: 10),
        for (final task in blocked)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: AppColors.dangerLight,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => context.push('/admin/report/${task.reportId}'),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.report_problem_outlined,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.report?.title ?? 'Tugas terkendala',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB93A39),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Consumer(
                              builder: (context, ref, _) {
                                final escalations =
                                    ref
                                        .watch(taskEscalationsProvider(task.id))
                                        .valueOrNull ??
                                    const [];
                                final open = escalations
                                    .where((e) => e.isOpen)
                                    .firstOrNull;
                                return Text(
                                  open != null
                                      ? '${open.type.label} - ${open.description}'
                                      : 'Petugas ${task.petugasName ?? ''} menandai kendala',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: Color(0xFFB93A39),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.relative(task.createdAt),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: AppColors.danger,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
