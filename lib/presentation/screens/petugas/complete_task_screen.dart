import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/task/dual_photo_uploader.dart';
import '../../widgets/task/gps_verification_badge.dart';

/// Selesaikan tugas: foto sebelum & sesudah + verifikasi GPS otomatis.
/// Submit diblokir bila posisi di luar radius toleransi.
class CompleteTaskScreen extends ConsumerWidget {
  const CompleteTaskScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskDetailProvider(taskId));
    final state = ref.watch(completeTaskControllerProvider);
    final controller = ref.read(completeTaskControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Selesaikan Tugas')),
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

          if (state.success) {
            return _SuccessView(onDone: () => context.go('/petugas/tasks'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Text(
                      task.report!.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task.report!.address,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SectionHeader(title: 'Foto bukti pengerjaan'),
                    const SizedBox(height: 10),
                    DualPhotoUploader(
                      beforePath: state.beforePath,
                      afterPath: state.afterPath,
                      onPick: (isBefore, source) => controller.pickPhoto(
                        isBefore: isBefore,
                        source: source,
                      ),
                    ),
                    const SizedBox(height: 16),
                    InfoCard(
                      icon: Icons.gps_fixed,
                      title: 'Verifikasi lokasi otomatis',
                      description:
                          'Posisimu akan dicek terhadap titik laporan. Maksimal '
                          '${AppConstants.gpsVerificationRadiusMeters.round()} meter agar bukti dianggap sah.',
                      color: const Color(0xFF2F6AA8),
                      background: AppColors.infoLight,
                    ),
                    if (AppConfig.isGpsSimAvailable) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                        decoration: BoxDecoration(
                          color: AppColors.purpleLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Simulasi GPS (khusus uji)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.purple,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    state.simulateAtLocation
                                        ? 'Posisi di titik laporan → verifikasi LULUS'
                                        : 'Posisi jauh dari titik → verifikasi GAGAL',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: state.simulateAtLocation,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.purple,
                              onChanged: controller.toggleSimulate,
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (state.gpsResult != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GpsVerificationBadge(
                          verified: state.gpsResult!.verified,
                          distanceMeters: state.gpsResult!.distanceMeters,
                        ),
                      ),
                    ],
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      InlineError(
                        icon: Icons.gps_off_outlined,
                        title: 'Tidak bisa mengirim',
                        description: state.errorMessage!,
                        compact: true,
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: PrimaryButton(
                    label: 'Kirim hasil pengerjaan',
                    loading: state.submitting,
                    onPressed: state.bothPhotosReady
                        ? () => controller.submit(task)
                        : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 36),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(36),
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: AppColors.primary,
              size: 66,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Hasil pengerjaan terkirim',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const Text(
            'Status tugas kini menunggu verifikasi admin dinas dan konfirmasi warga pelapor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const Spacer(),
          PrimaryButton(label: 'Kembali ke daftar tugas', onPressed: onDone),
        ],
      ),
    );
  }
}
