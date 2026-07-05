import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/task_model.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_image.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/task/gps_verification_badge.dart';
import '../../widgets/task/task_card.dart';

/// Verifikasi hasil kerja: list task `pending_review`, lihat foto
/// sebelum-sesudah + status GPS, lalu setujui / minta revisi.
class VerifyCompletedScreen extends ConsumerWidget {
  const VerifyCompletedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(allTasksProvider);
    final pending = ref.watch(pendingReviewTasksProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Text(
              'Verifikasi Selesai',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: tasksAsync,
              builder: (_) {
                if (pending.isEmpty) {
                  return const EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: 'Tidak ada yang menunggu',
                    message:
                        'Hasil kerja petugas yang perlu diverifikasi akan muncul di sini.',
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(allTasksProvider);
                    await Future<void>.delayed(
                      const Duration(milliseconds: 400),
                    );
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: pending.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = pending[index];
                      return TaskCard(
                        task: task,
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: AppColors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(22),
                            ),
                          ),
                          builder: (_) => _VerifySheet(task: task),
                        ),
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

/// Bottom sheet peninjauan bukti + keputusan.
class _VerifySheet extends ConsumerStatefulWidget {
  const _VerifySheet({required this.task});

  final FieldTask task;

  @override
  ConsumerState<_VerifySheet> createState() => _VerifySheetState();
}

class _VerifySheetState extends ConsumerState<_VerifySheet> {
  bool _busy = false;

  Future<void> _decide(ReviewDecision decision) async {
    final admin = ref.read(currentUserProvider);
    if (admin == null) return;

    String? notes;
    if (decision == ReviewDecision.revisionRequested) {
      final controller = TextEditingController();
      notes = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(
            'Catatan revisi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: TextField(
            controller: controller,
            maxLines: 3,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Jelaskan bagian yang harus diperbaiki petugas.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Kirim'),
            ),
          ],
        ),
      );
      if (notes == null) return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .submitReview(
            task: widget.task,
            reviewer: admin,
            decision: decision,
            notes: notes,
          );
      ref.invalidate(taskReviewsProvider(widget.task.id));
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              decision == ReviewDecision.approved
                  ? 'Hasil kerja disetujui.'
                  : 'Permintaan revisi dikirim ke petugas.',
            ),
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final photosAsync = ref.watch(taskPhotosProvider(task.id));
    final reviews =
        ref.watch(taskReviewsProvider(task.id)).valueOrNull ?? const [];
    final wargaConfirmed = reviews.any(
      (r) => r.reviewerRole == 'warga' && r.decision == ReviewDecision.approved,
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .78,
      maxChildSize: .94,
      builder: (context, scrollController) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  task.report?.title ?? 'Tugas',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${task.report?.address ?? '-'} - dikerjakan ${task.petugasName ?? 'petugas'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                photosAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text('Gagal memuat foto: $e'),
                  data: (photos) {
                    final before = photos.where((p) => p.isBefore).firstOrNull;
                    final after = photos.where((p) => !p.isBefore).firstOrNull;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (before != null)
                                    AppImage(
                                      source: before.imageUrl,
                                      height: 130,
                                    ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Sebelum',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (after != null)
                                    AppImage(
                                      source: after.imageUrl,
                                      height: 130,
                                    ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Sesudah',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (after != null)
                          GpsVerificationBadge(
                            verified: after.gpsVerified,
                            distanceMeters: after.distanceMeters,
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: wargaConfirmed
                        ? AppColors.primaryLight
                        : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        wargaConfirmed
                            ? Icons.check_circle_outline
                            : Icons.hourglass_top,
                        size: 18,
                        color: wargaConfirmed
                            ? AppColors.primaryDark
                            : const Color(0xFFA9690D),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          wargaConfirmed
                              ? 'Warga pelapor sudah mengonfirmasi hasil.'
                              : 'Warga pelapor belum mengonfirmasi hasil. '
                                    'Tombol "Setujui" terbuka setelah warga '
                                    'mengonfirmasi.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: wargaConfirmed
                                ? AppColors.primaryDark
                                : const Color(0xFFA9690D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _decide(ReviewDecision.revisionRequested),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: const Text('Minta revisi'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Setujui',
                      loading: _busy,
                      // Persetujuan admin hanya dibuka setelah warga pelapor
                      // mengonfirmasi (lihat juga guard di submitReview).
                      onPressed: wargaConfirmed
                          ? () => _decide(ReviewDecision.approved)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
