import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../providers/report_providers.dart';
import '../../../widgets/common/info_card.dart';
import '../../../widgets/common/section_header.dart';
import '../../../widgets/map/report_map_view.dart';

/// Langkah 2: lokasi GPS otomatis + deskripsi + urgensi + toggle anonim.
class CreateReportStep2 extends ConsumerStatefulWidget {
  const CreateReportStep2({super.key});

  @override
  ConsumerState<CreateReportStep2> createState() => _CreateReportStep2State();
}

class _CreateReportStep2State extends ConsumerState<CreateReportStep2> {
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: ref.read(createReportControllerProvider).description,
    );
    // Deteksi lokasi otomatis saat langkah dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(createReportControllerProvider);
      if (!state.hasLocation && !state.locating) {
        ref.read(createReportControllerProvider.notifier).detectLocation();
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createReportControllerProvider);
    final controller = ref.read(createReportControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi dan urgensi',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        const Text(
          'Pastikan titik lokasi benar agar petugas mudah menuju tempat.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: state.locationError != null
                  ? AppColors.danger
                  : AppColors.softBorder,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 130,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: state.hasLocation
                      ? ReportMapView(
                          reports: const [],
                          center: LatLng(state.latitude!, state.longitude!),
                          zoom: 16,
                          interactive: false,
                        )
                      : Container(
                          color: AppColors.skeleton,
                          child: Center(
                            child: state.locating
                                ? const CircularProgressIndicator()
                                : const Icon(
                                    Icons.location_searching,
                                    color: AppColors.textTertiary,
                                    size: 34,
                                  ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.address ??
                              (state.locating
                                  ? 'Mendeteksi lokasi...'
                                  : 'Lokasi belum terdeteksi'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          state.accuracyMeters != null
                              ? 'Akurasi GPS sekitar ${state.accuracyMeters!.round()} meter'
                              : 'Ketuk "Deteksi ulang" bila titik belum pas',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: state.locating
                        ? null
                        : controller.detectLocation,
                    child: Text(
                      state.hasLocation ? 'Deteksi ulang' : 'Gunakan lokasi',
                    ),
                  ),
                ],
              ),
              if (state.locationError != null) ...[
                const SizedBox(height: 8),
                InlineError(
                  icon: Icons.gps_off_outlined,
                  title: 'GPS gagal mendeteksi lokasi',
                  description: state.locationError!,
                  compact: true,
                ),
                if (AppConfig.isDemoMode) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: controller.useFallbackLocation,
                      icon: const Icon(Icons.push_pin_outlined, size: 16),
                      label: const Text('Pakai titik default (mode demo)'),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descriptionController,
          onChanged: controller.setDescription,
          maxLines: 4,
          maxLength: 300,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(
            labelText: 'Deskripsi singkat',
            hintText: 'Contoh: Lubang cukup dalam dan berbahaya untuk motor.',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        const SectionHeader(title: 'Tingkat urgensi'),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final urgency in Urgency.values) ...[
              Expanded(
                child: _UrgencyChoice(
                  urgency: urgency,
                  selected: state.urgency == urgency,
                  onTap: () => controller.setUrgency(urgency),
                ),
              ),
              if (urgency != Urgency.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.softBorder),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kirim anonim',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Nama tidak ditampilkan ke publik.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: state.isAnonymous,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                onChanged: controller.setAnonymous,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UrgencyChoice extends StatelessWidget {
  const _UrgencyChoice({
    required this.urgency,
    required this.selected,
    required this.onTap,
  });

  final Urgency urgency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 46,
        decoration: BoxDecoration(
          color: selected
              ? urgency.color.withValues(alpha: .12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? urgency.color : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Center(
          child: Text(
            urgency.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? urgency.color : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
