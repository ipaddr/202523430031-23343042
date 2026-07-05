import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/task_model.dart';
import '../common/category_chip.dart';
import '../common/status_badge.dart';

/// Kartu tugas petugas lapangan: kategori, alamat, SLA, progres.
class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.task, this.onTap});

  final FieldTask task;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final report = task.report;
    final slaLabel = task.slaDeadline == null
        ? null
        : Formatters.slaRemaining(task.slaDeadline!);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: task.slaOverdue
                  ? AppColors.dangerLight
                  : AppColors.softBorder,
              width: task.slaOverdue ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBox(
                    icon: report?.category.icon ?? Icons.assignment_outlined,
                    color: report?.category.color ?? AppColors.primary,
                    background:
                        report?.category.background ?? AppColors.primaryLight,
                    size: 46,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                report?.title ??
                                    'Tugas ${task.id.substring(0, 8)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.25,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TaskStatusBadge(status: task.status),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          report?.address ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (slaLabel != null) ...[
                              Icon(
                                Icons.timer_outlined,
                                size: 14,
                                color: task.slaOverdue
                                    ? AppColors.danger
                                    : AppColors.textTertiary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'SLA $slaLabel',
                                style: TextStyle(
                                  color: task.slaOverdue
                                      ? AppColors.danger
                                      : AppColors.textTertiary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            const Icon(
                              Icons.access_time,
                              size: 14,
                              color: AppColors.textTertiary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              Formatters.relative(task.createdAt),
                              style: const TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (task.status == TaskStatus.inProgress ||
                  task.status == TaskStatus.blocked) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: task.progressPercent / 100,
                    minHeight: 5,
                    backgroundColor: AppColors.skeleton,
                    color: task.status == TaskStatus.blocked
                        ? AppColors.danger
                        : AppColors.warning,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Progres ${task.progressPercent}%',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
