import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../providers/report_providers.dart';
import '../../../widgets/common/app_image.dart';
import '../../../widgets/common/info_card.dart';

/// Langkah 3: ringkasan + info dinas tujuan otomatis sebelum kirim.
class CreateReportStep3 extends ConsumerWidget {
  const CreateReportStep3({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createReportControllerProvider);
    final category = state.category!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Konfirmasi laporan',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        const Text(
          'Cek ringkasan sebelum laporan diteruskan ke dinas terkait.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        if (state.imagePaths.isNotEmpty)
          AppImage(
            source: state.imagePaths.first,
            height: 176,
            width: double.infinity,
            radius: 18,
          )
        else
          Container(
            height: 176,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  category.background,
                  category.color.withValues(alpha: .72),
                ],
              ),
            ),
            child: Center(
              child: Icon(
                category.icon,
                size: 72,
                color: Colors.white.withValues(alpha: .6),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.softBorder),
          ),
          child: Column(
            children: [
              _SummaryRow(label: 'Kategori', value: category.label),
              _SummaryRow(label: 'Lokasi', value: state.address ?? '-'),
              _SummaryRow(label: 'Urgensi', value: state.urgency.label),
              _SummaryRow(label: 'Deskripsi', value: state.description.trim()),
              _SummaryRow(
                label: 'Anonim',
                value: state.isAnonymous ? 'Ya' : 'Tidak',
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        InfoCard(
          icon: Icons.account_balance_outlined,
          title: 'Diteruskan ke ${category.dinasName}',
          description:
              '${category.bidang} akan menerima laporan beserta foto, lokasi, dan tingkat urgensi.',
        ),
        if (state.savedOffline) ...[
          const SizedBox(height: 12),
          const InfoCard(
            icon: Icons.cloud_off_outlined,
            title: 'Koneksi terputus - laporan disimpan',
            description:
                'Laporan masuk antrian offline dan akan dikirim otomatis saat koneksi kembali.',
            color: Color(0xFFA9690D),
            background: AppColors.warningLight,
          ),
        ],
        if (state.errorMessage != null) ...[
          const SizedBox(height: 12),
          InlineError(
            icon: Icons.error_outline,
            title: 'Gagal mengirim',
            description: state.errorMessage!,
            compact: true,
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.softBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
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
