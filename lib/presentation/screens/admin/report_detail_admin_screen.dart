import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/report_model.dart';
import '../../../data/models/user_model.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/report_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_image.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/info_card.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/report/timeline_item.dart';

/// Detail laporan versi admin: verifikasi, tolak, atau assign ke petugas.
class ReportDetailAdminScreen extends ConsumerWidget {
  const ReportDetailAdminScreen({super.key, required this.reportId});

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
          return _AdminReportBody(report: report);
        },
      ),
    );
  }
}

class _AdminReportBody extends ConsumerStatefulWidget {
  const _AdminReportBody({required this.report});

  final Report report;

  @override
  ConsumerState<_AdminReportBody> createState() => _AdminReportBodyState();
}

class _AdminReportBodyState extends ConsumerState<_AdminReportBody> {
  bool _busy = false;

  Future<void> _verify() async {
    final admin = ref.read(currentUserProvider);
    if (admin == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(reportRepositoryProvider)
          .verifyReport(widget.report, admin);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Laporan diverifikasi.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final admin = ref.read(currentUserProvider);
    if (admin == null) return;
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Tolak laporan?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Alasan penolakan (mis. duplikat, bukan wewenang dinas).',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim().isEmpty
                  ? 'Tidak memenuhi kriteria laporan.'
                  : controller.text.trim(),
            ),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (reason == null) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(reportRepositoryProvider)
          .rejectReport(widget.report, admin, reason);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assign() async {
    final admin = ref.read(currentUserProvider);
    if (admin == null) return;

    final petugas = await showModalBottomSheet<AppUser>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => const _PetugasPicker(),
    );
    if (petugas == null) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .assignTask(report: widget.report, petugas: petugas, admin: admin);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tugas diberikan ke ${petugas.name}.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal assign: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final timeline = ref.watch(reportTimelineProvider(report.id));
    final canAssign =
        report.status == ReportStatus.newReport ||
        report.status == ReportStatus.verified;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              if (report.imageUrls.isNotEmpty)
                AppImage(
                  source: report.imageUrls.first,
                  height: 190,
                  width: double.infinity,
                  radius: 18,
                ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: report.status),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  UrgencyBadge(urgency: report.urgency),
                  if (report.upvoteCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${report.upvoteCount} dukungan warga',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.softBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Info(
                      'Pelapor',
                      report.isAnonymous
                          ? 'Anonim'
                          : (report.reporterName ?? 'Warga'),
                    ),
                    _Info('Waktu', Formatters.shortDateTime(report.createdAt)),
                    _Info('Alamat', report.address),
                    _Info(
                      'Kategori',
                      '${report.category.label} (${report.category.dinasName})',
                    ),
                    _Info('Deskripsi', report.description, isLast: true),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Timeline'),
              const SizedBox(height: 12),
              timeline.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Text('Gagal memuat: $e'),
                data: (entries) => TimelineList(
                  entries: entries,
                  finished: !report.status.isActive,
                ),
              ),
              if (report.status == ReportStatus.pendingReview) ...[
                const SizedBox(height: 12),
                const InfoCard(
                  icon: Icons.fact_check_outlined,
                  title: 'Menunggu verifikasi hasil',
                  description:
                      'Buka tab Verifikasi untuk meninjau foto bukti pekerjaan petugas.',
                ),
              ],
            ],
          ),
        ),
        if (canAssign)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Row(
                children: [
                  if (report.status == ReportStatus.newReport) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _reject,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : _verify,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text('Verifikasi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    flex: report.status == ReportStatus.newReport ? 1 : 2,
                    child: PrimaryButton(
                      label: 'Assign petugas',
                      loading: _busy,
                      onPressed: _assign,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Bottom sheet daftar petugas aktif untuk penugasan.
class _PetugasPicker extends ConsumerWidget {
  const _PetugasPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petugasAsync = ref.watch(activePetugasProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih petugas lapangan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hanya petugas aktif yang ditampilkan.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            petugasAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Gagal memuat petugas: $e'),
              data: (list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Belum ada akun petugas aktif. Buat akun petugas terlebih dahulu.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final petugas in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.warning,
                          child: Text(
                            petugas.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          petugas.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          '${petugas.dinasName ?? 'Petugas'} - ${petugas.taskCompletedCount} tugas selesai',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: () => Navigator.pop(context, petugas),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value, {this.isLast = false});

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
