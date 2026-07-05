import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../providers/report_providers.dart';
import '../../../widgets/common/app_button.dart';
import 'create_report_step1.dart';
import 'create_report_step2.dart';
import 'create_report_step3.dart';

/// Alur buat laporan 3 langkah (StateNotifier: CreateReportController).
class CreateReportFlow extends ConsumerWidget {
  const CreateReportFlow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createReportControllerProvider);
    final controller = ref.read(createReportControllerProvider.notifier);

    // Selesai: tampilkan layar sukses (terkirim atau tersimpan offline).
    if (state.submittedReport != null || state.savedOffline) {
      return _SuccessScreen(state: state);
    }

    Future<void> onNext() async {
      if (state.step == 2) {
        await controller.submit();
        return;
      }
      if (!controller.next()) {
        final message = ref.read(createReportControllerProvider).errorMessage;
        if (message != null && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (state.step == 0) {
              context.pop();
            } else {
              controller.back();
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Buat Laporan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: _StepIndicator(current: state.step),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: SingleChildScrollView(
                key: ValueKey(state.step),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: switch (state.step) {
                  0 => const CreateReportStep1(),
                  1 => const CreateReportStep2(),
                  _ => const CreateReportStep3(),
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: PrimaryButton(
                label: state.step == 2 ? 'Kirim laporan' : 'Lanjut',
                loading: state.submitting,
                onPressed: onNext,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});

  final int current;

  static const _labels = ['Foto', 'Lokasi', 'Kirim'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: i <= current ? AppColors.primary : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: i <= current ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Center(
                  child: i < current
                      ? const Icon(Icons.check, size: 15, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: i <= current
                                ? Colors.white
                                : AppColors.textTertiary,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _labels[i],
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: i <= current
                      ? AppColors.primaryDark
                      : AppColors.textTertiary,
                ),
              ),
            ],
          ),
          if (i < 2)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 16, left: 6, right: 6),
                color: i < current ? AppColors.primary : AppColors.skeleton,
              ),
            ),
        ],
      ],
    );
  }
}

class _SuccessScreen extends StatelessWidget {
  const _SuccessScreen({required this.state});

  final CreateReportState state;

  @override
  Widget build(BuildContext context) {
    final offline = state.submittedReport == null;
    final report = state.submittedReport;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 36),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 124,
                height: 124,
                decoration: BoxDecoration(
                  color: offline
                      ? AppColors.warningLight
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(36),
                ),
                child: Icon(
                  offline
                      ? Icons.cloud_upload_outlined
                      : Icons.check_circle_outline,
                  color: offline ? AppColors.warning : AppColors.primary,
                  size: 66,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                offline
                    ? 'Laporan tersimpan offline'
                    : 'Laporan berhasil dikirim',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                offline
                    ? 'Koneksi belum tersedia. Laporan akan dikirim otomatis begitu koneksi kembali.'
                    : 'Nomor laporan ${Formatters.reportNumber(report!.id, report.createdAt)}. Kamu bisa memantau progresnya dari timeline laporan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              if (!offline)
                PrimaryButton(
                  label: 'Lihat detail laporan',
                  onPressed: () {
                    context.pushReplacement('/warga/report/${report!.id}');
                  },
                ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/warga/home'),
                child: const Text('Kembali ke beranda'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
