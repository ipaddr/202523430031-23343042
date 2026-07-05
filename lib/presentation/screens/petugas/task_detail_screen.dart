import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/task_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_image.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/report/timeline_item.dart';
import '../../widgets/task/gps_verification_badge.dart';
import '../../widgets/task/progress_slider.dart';

/// Detail tugas petugas: info laporan asli (read-only), navigasi ke lokasi,
/// mulai kerjakan, update progres, selesaikan, atau ajukan kendala.
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskDetailProvider(taskId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tugas')),
      body: taskAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat tugas',
          message: '$e',
          isError: true,
        ),
        data: (task) {
          if (task == null || task.report == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Tugas tidak ditemukan',
              message: 'Tugas mungkin sudah ditutup.',
            );
          }
          return _TaskDetailBody(task: task);
        },
      ),
    );
  }
}

class _TaskDetailBody extends ConsumerStatefulWidget {
  const _TaskDetailBody({required this.task});

  final FieldTask task;

  @override
  ConsumerState<_TaskDetailBody> createState() => _TaskDetailBodyState();
}

class _TaskDetailBodyState extends ConsumerState<_TaskDetailBody> {
  bool _busy = false;

  Future<void> _openNavigation() async {
    final report = widget.task.report!;
    // Buka aplikasi Google Maps untuk rute ke lokasi laporan.
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${report.latitude},${report.longitude}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak bisa membuka aplikasi peta.')),
        );
      }
    }
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      await ref.read(taskRepositoryProvider).startTask(widget.task);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateProgress(int percent) async {
    try {
      await ref
          .read(taskRepositoryProvider)
          .updateProgress(widget.task, percent);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final report = task.report!;
    final timeline = ref.watch(taskTimelineProvider(task.id));
    final escalations =
        ref.watch(taskEscalationsProvider(task.id)).valueOrNull ?? const [];
    final openEscalation = escalations.where((e) => e.isOpen).firstOrNull;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              // ── Info laporan asli (read-only) ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.softBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TaskStatusBadge(status: task.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (report.imageUrls.isNotEmpty) ...[
                      AppImage(
                        source: report.imageUrls.first,
                        height: 150,
                        width: double.infinity,
                      ),
                      const SizedBox(height: 10),
                    ],
                    _Meta(Icons.place_outlined, report.address),
                    const SizedBox(height: 5),
                    _Meta(
                      Icons.category_outlined,
                      '${report.category.label} - urgensi ${report.urgency.label.toLowerCase()}',
                    ),
                    const SizedBox(height: 5),
                    if (task.slaDeadline != null)
                      _Meta(
                        Icons.timer_outlined,
                        'Target SLA ${Formatters.shortDateTime(task.slaDeadline!)} (${Formatters.slaRemaining(task.slaDeadline!)})',
                        color: task.slaOverdue ? AppColors.danger : null,
                      ),
                    if (report.description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        report.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlineActionButton(
                      icon: Icons.navigation_outlined,
                      label: 'Navigasi ke lokasi',
                      foreground: AppColors.primaryDark,
                      onPressed: _openNavigation,
                    ),
                  ],
                ),
              ),

              // ── Kendala terbuka ──
              if (openEscalation != null) ...[
                const SizedBox(height: 14),
                InfoCard(
                  icon: openEscalation.type.icon,
                  title: 'Kendala: ${openEscalation.type.label}',
                  description: openEscalation.description,
                  color: AppColors.danger,
                  background: AppColors.dangerLight,
                ),
              ],

              // ── Foto bukti terunggah (setelah selesai dikerjakan) ──
              if (task.status == TaskStatus.pendingReview ||
                  task.status == TaskStatus.done) ...[
                const SizedBox(height: 20),
                const SectionHeader(title: 'Foto bukti pengerjaan'),
                const SizedBox(height: 10),
                Consumer(
                  builder: (context, ref, _) {
                    final photosAsync = ref.watch(taskPhotosProvider(task.id));
                    return photosAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (e, _) => Text(
                        'Gagal memuat foto: $e',
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                      data: (photos) {
                        if (photos.isEmpty) {
                          return const Text(
                            'Belum ada foto bukti.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          );
                        }
                        final before = photos
                            .where((p) => p.isBefore)
                            .firstOrNull;
                        final after = photos
                            .where((p) => !p.isBefore)
                            .firstOrNull;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (before != null)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppImage(
                                          source: before.imageUrl,
                                          height: 120,
                                        ),
                                        const SizedBox(height: 5),
                                        const Text(
                                          'Sebelum',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (before != null && after != null)
                                  const SizedBox(width: 10),
                                if (after != null)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppImage(
                                          source: after.imageUrl,
                                          height: 120,
                                        ),
                                        const SizedBox(height: 5),
                                        const Text(
                                          'Sesudah',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            GpsVerificationBadge(
                              verified: photos.any((p) => p.gpsVerified),
                              distanceMeters:
                                  (after ?? photos.last).distanceMeters,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],

              // ── Update progres (saat dikerjakan) ──
              if (task.status == TaskStatus.inProgress) ...[
                const SizedBox(height: 20),
                const SectionHeader(title: 'Progres pengerjaan'),
                const SizedBox(height: 10),
                ProgressSelector(
                  value: task.progressPercent,
                  onChanged: _updateProgress,
                ),
              ],

              const SizedBox(height: 20),
              const SectionHeader(title: 'Timeline tugas'),
              const SizedBox(height: 12),
              timeline.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Text(
                  'Gagal memuat timeline: $e',
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
                data: (entries) => TimelineList(
                  entries: entries,
                  finished: task.status == TaskStatus.done,
                ),
              ),
            ],
          ),
        ),

        // ── Aksi bawah sesuai status ──
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
            child: switch (task.status) {
              TaskStatus.assigned => PrimaryButton(
                label: 'Mulai kerjakan',
                loading: _busy,
                icon: Icons.play_arrow_rounded,
                onPressed: _start,
              ),
              TaskStatus.blocked => PrimaryButton(
                label: 'Lanjutkan pengerjaan',
                loading: _busy,
                icon: Icons.refresh,
                onPressed: _start,
              ),
              TaskStatus.inProgress => Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/petugas/task/${task.id}/escalate'),
                      icon: const Icon(Icons.report_problem_outlined, size: 18),
                      label: const Text('Ajukan kendala'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Selesaikan',
                      icon: Icons.check,
                      onPressed: () =>
                          context.push('/petugas/task/${task.id}/complete'),
                    ),
                  ),
                ],
              ),
              TaskStatus.pendingReview => const InfoCard(
                icon: Icons.hourglass_top,
                title: 'Menunggu verifikasi',
                description:
                    'Hasil kerjamu sedang direview admin dinas dan warga pelapor.',
              ),
              TaskStatus.done => const InfoCard(
                icon: Icons.verified_outlined,
                title: 'Tugas selesai',
                description: 'Hasil kerja sudah disetujui semua pihak.',
                color: AppColors.primaryDark,
                background: AppColors.primaryLight,
              ),
            },
          ),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: color ?? AppColors.textTertiary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color ?? AppColors.textSecondary,
              fontSize: 12,
              height: 1.4,
              fontWeight: color != null ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
