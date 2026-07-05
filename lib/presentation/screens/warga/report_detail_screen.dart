import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/rating_model.dart';
import '../../../data/models/report_model.dart';
import '../../../data/models/task_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/report_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_image.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/report/timeline_item.dart';
import '../../widgets/task/gps_verification_badge.dart';

/// Detail laporan warga: foto, status, timeline, upvote,
/// dan tombol konfirmasi hasil saat perbaikan menunggu review.
class ReportDetailScreen extends ConsumerWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(reportDetailProvider(reportId));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Laporan')),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat laporan',
          message: '$e',
          isError: true,
        ),
        data: (report) {
          if (report == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Laporan tidak ditemukan',
              message: 'Laporan mungkin sudah dihapus.',
            );
          }
          return _ReportDetailBody(report: report);
        },
      ),
    );
  }
}

class _ReportDetailBody extends ConsumerWidget {
  const _ReportDetailBody({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeline = ref.watch(reportTimelineProvider(report.id));
    final upvoted = ref.watch(upvoteControllerProvider).contains(report.id);
    final user = ref.watch(currentUserProvider);
    final isOwner = user?.id == report.userId;

    final needsConfirmation =
        isOwner && report.status == ReportStatus.pendingReview;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        if (report.imageUrls.isNotEmpty)
          SizedBox(
            height: 210,
            child: PageView(
              children: [
                for (final url in report.imageUrls)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: AppImage(
                      source: url,
                      width: double.infinity,
                      radius: 20,
                    ),
                  ),
              ],
            ),
          )
        else
          Container(
            height: 180,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  report.category.background,
                  report.category.color.withValues(alpha: .7),
                ],
              ),
            ),
            child: Center(
              child: Icon(
                report.category.icon,
                size: 84,
                color: Colors.white.withValues(alpha: .4),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                report.title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: report.status),
          ],
        ),
        const SizedBox(height: 12),
        _MetaRow(icon: Icons.place_outlined, text: report.address),
        const SizedBox(height: 6),
        _MetaRow(
          icon: Icons.access_time,
          text:
              'Dilaporkan ${Formatters.shortDateTime(report.createdAt)} - ${report.isAnonymous ? 'anonim' : (report.reporterName ?? 'warga')}',
        ),
        const SizedBox(height: 6),
        _MetaRow(
          icon: Icons.flag_outlined,
          text: 'Urgensi ${report.urgency.label.toLowerCase()}',
        ),
        if (report.description.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            report.description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => ref
                    .read(upvoteControllerProvider.notifier)
                    .toggle(report.id),
                icon: Icon(
                  upvoted ? Icons.arrow_circle_up : Icons.arrow_upward,
                  color: upvoted ? AppColors.primary : null,
                ),
                label: Text(
                  upvoted
                      ? '${report.upvoteCount} didukung'
                      : '${report.upvoteCount} dukungan',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tautan laporan disalin (simulasi).'),
                    ),
                  );
                },
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Bagikan'),
              ),
            ),
          ],
        ),
        if (needsConfirmation) ...[
          const SizedBox(height: 22),
          _ConfirmationSection(report: report),
        ],
        if (report.status == ReportStatus.done) ...[
          const SizedBox(height: 22),
          _RatingSection(report: report),
        ],
        const SizedBox(height: 24),
        const SectionHeader(title: 'Timeline penanganan'),
        const SizedBox(height: 14),
        timeline.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(
            'Gagal memuat timeline: $e',
            style: const TextStyle(color: AppColors.danger, fontSize: 12),
          ),
          data: (entries) =>
              TimelineList(entries: entries, finished: !report.status.isActive),
        ),
        const SizedBox(height: 18),
        if (report.assignedDinas != null)
          InfoCard(
            icon: Icons.account_balance_outlined,
            title: 'Ditangani ${report.assignedDinas}',
            description:
                '${report.category.bidang} bertanggung jawab atas tindak lanjut laporan ini.',
          ),
        if (report.upvoteCount >= 15) ...[
          const SizedBox(height: 10),
          const InfoCard(
            icon: Icons.auto_awesome,
            title: 'AI insight',
            description:
                'Laporan ini diprioritaskan tinggi karena mendapat banyak dukungan warga sekitar.',
          ),
        ],
      ],
    );
  }
}

/// Konfirmasi hasil perbaikan oleh warga pelapor (loop kepercayaan).
class _ConfirmationSection extends ConsumerStatefulWidget {
  const _ConfirmationSection({required this.report});

  final Report report;

  @override
  ConsumerState<_ConfirmationSection> createState() =>
      _ConfirmationSectionState();
}

class _ConfirmationSectionState extends ConsumerState<_ConfirmationSection> {
  bool _submitting = false;

  Future<void> _review(FieldTask task, ReviewDecision decision) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    String? notes;
    if (decision == ReviewDecision.revisionRequested) {
      notes = await _askNotes();
      if (notes == null) return; // batal
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .submitReview(
            task: task,
            reviewer: user,
            decision: decision,
            notes: notes,
          );
      ref.invalidate(taskReviewsProvider(task.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              decision == ReviewDecision.approved
                  ? 'Terima kasih! Konfirmasimu tercatat.'
                  : 'Permintaan revisi terkirim ke petugas.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<String?> _askNotes() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Apa yang masih kurang?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Lubang masih terlihat di sisi kiri jalan.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Kirim revisi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(taskForReportProvider(widget.report.id));

    return taskAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (task) {
        if (task == null) return const SizedBox.shrink();
        final reviews =
            ref.watch(taskReviewsProvider(task.id)).valueOrNull ?? const [];
        final alreadyConfirmed = reviews.any(
          (r) => r.reviewerRole == 'warga' && r.reviewerId != '',
        );
        final photosAsync = ref.watch(taskPhotosProvider(task.id));

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F7F3),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primaryMuted),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.done_all, color: AppColors.primaryDark, size: 19),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Perbaikan dilaporkan selesai',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                alreadyConfirmed
                    ? 'Kamu sudah memberi konfirmasi. Menunggu proses penutupan laporan.'
                    : 'Cek foto sebelum-sesudah lalu konfirmasi apakah hasilnya sudah sesuai.',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              photosAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (photos) {
                  if (photos.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          for (final photo in photos.take(2)) ...[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppImage(source: photo.imageUrl, height: 110),
                                  const SizedBox(height: 5),
                                  Text(
                                    photo.isBefore ? 'Sebelum' : 'Sesudah',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (photo != photos.take(2).last)
                              const SizedBox(width: 10),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      GpsVerificationBadge(
                        verified: photos.any((p) => p.gpsVerified),
                        distanceMeters: photos.last.distanceMeters,
                      ),
                    ],
                  );
                },
              ),
              if (!alreadyConfirmed) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => _review(
                                task,
                                ReviewDecision.revisionRequested,
                              ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: const Text('Minta revisi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Setujui hasil',
                        loading: _submitting,
                        onPressed: () => _review(task, ReviewDecision.approved),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Penilaian hasil perbaikan oleh warga (bintang 1-5 + komentar) —
/// terbuka untuk semua warga setelah laporan berstatus `done`.
class _RatingSection extends ConsumerStatefulWidget {
  const _RatingSection({required this.report});

  final Report report;

  @override
  ConsumerState<_RatingSection> createState() => _RatingSectionState();
}

class _RatingSectionState extends ConsumerState<_RatingSection> {
  final _commentController = TextEditingController();
  int _stars = 0; // 0 = belum memilih (pakai rating lama bila ada)
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit(int stars) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(reportRepositoryProvider)
          .submitRating(
            reportId: widget.report.id,
            user: user,
            stars: stars,
            comment: _commentController.text,
          );
      ref.invalidate(reportRatingsProvider(widget.report.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Terima kasih atas penilaianmu!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengirim rating: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ratingsAsync = ref.watch(reportRatingsProvider(widget.report.id));
    final user = ref.watch(currentUserProvider);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.softBorder),
      ),
      child: ratingsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(18),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text(
          'Gagal memuat rating: $e',
          style: const TextStyle(color: AppColors.danger, fontSize: 12),
        ),
        data: (ratings) {
          final average = ReportRating.average(ratings);
          final myRating = ratings
              .where((r) => r.userId == user?.id)
              .firstOrNull;
          // Bintang yang tampil di picker: pilihan baru > rating lama.
          final pickerStars = _stars > 0 ? _stars : (myRating?.stars ?? 0);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.star_rate_rounded,
                      color: AppColors.warning, size: 20),
                  SizedBox(width: 7),
                  Text(
                    'Penilaian hasil perbaikan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              if (ratings.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      average.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StarRow(value: average, size: 17),
                        const SizedBox(height: 2),
                        Text(
                          '${ratings.length} penilaian warga',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final rating in ratings) ...[
                  const Divider(height: 18, color: AppColors.softBorder),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (rating.userId == user?.id)
                              ? '${rating.userName ?? 'Warga'} (kamu)'
                              : rating.userName ?? 'Warga',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _StarRow(value: rating.stars.toDouble(), size: 13),
                    ],
                  ),
                  if (rating.comment != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      rating.comment!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    Formatters.relative(rating.createdAt),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ] else ...[
                const SizedBox(height: 8),
                const Text(
                  'Belum ada penilaian. Jadilah yang pertama menilai hasil '
                  'perbaikan ini.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                myRating == null ? 'Beri penilaianmu' : 'Perbarui penilaianmu',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    GestureDetector(
                      onTap: _submitting
                          ? null
                          : () => setState(() => _stars = i),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 2),
                        child: Icon(
                          i <= pickerStars
                              ? Icons.star_rate_rounded
                              : Icons.star_outline_rounded,
                          size: 34,
                          color: i <= pickerStars
                              ? AppColors.warning
                              : AppColors.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _commentController,
                maxLines: 2,
                maxLength: 200,
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: myRating?.comment ??
                      'Komentar (opsional), mis. hasilnya rapi dan cepat.',
                ),
              ),
              const SizedBox(height: 6),
              PrimaryButton(
                label: myRating == null
                    ? 'Kirim penilaian'
                    : 'Perbarui penilaian',
                loading: _submitting,
                onPressed:
                    pickerStars > 0 ? () => _submit(pickerStars) : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Baris bintang statis (mendukung nilai pecahan lewat pembulatan setengah).
class _StarRow extends StatelessWidget {
  const _StarRow({required this.value, this.size = 15});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            value >= i - .25
                ? Icons.star_rate_rounded
                : (value >= i - .75
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
            size: size,
            color: AppColors.warning,
          ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textTertiary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
