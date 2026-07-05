import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/report_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/report_providers.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/status_badge.dart';
import '../../widgets/map/report_map_view.dart';

/// Peta laporan warga: pin berwarna per status, filter kategori,
/// kartu preview di bawah saat pin dipilih.
class WargaMapScreen extends ConsumerStatefulWidget {
  const WargaMapScreen({super.key});

  @override
  ConsumerState<WargaMapScreen> createState() => _WargaMapScreenState();
}

class _WargaMapScreenState extends ConsumerState<WargaMapScreen> {
  Report? _selected;
  final _mapController = ReportMapController();
  LatLng? _myLocation;
  bool _locating = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      final pos = await ref.read(locationServiceProvider).currentPosition();
      final target = LatLng(pos.latitude, pos.longitude);
      setState(() => _myLocation = target);
      await _mapController.moveTo(target, zoom: 16);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(allReportsProvider);
    final filter = ref.watch(homeCategoryFilterProvider);
    final reports = reportsAsync.valueOrNull ?? const <Report>[];
    final filtered = filter == null
        ? reports
        : reports.where((r) => r.category == filter).toList();

    return Stack(
      children: [
        Positioned.fill(
          child: ReportMapView(
            reports: filtered,
            selectedId: _selected?.id,
            controller: _mapController,
            userLocation: _myLocation,
            onTapReport: (report) => setState(() => _selected = report),
          ),
        ),
        // Filter kategori mengambang di atas peta.
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CategoryFilterStrip(
              selected: filter,
              onChanged: (value) {
                ref.read(homeCategoryFilterProvider.notifier).state = value;
                setState(() => _selected = null);
              },
            ),
          ),
        ),
        // Tombol "lokasi saya" - di atas kartu preview agar tidak tertutup.
        Positioned(
          right: 16,
          bottom: _selected != null ? 148 : 20,
          child: Material(
            color: AppColors.surface,
            shape: const CircleBorder(),
            elevation: 4,
            shadowColor: Colors.black26,
            child: InkWell(
              onTap: _locating ? null : _goToMyLocation,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _locating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Icon(
                        Icons.my_location_outlined,
                        color: AppColors.primaryDark,
                        size: 22,
                      ),
              ),
            ),
          ),
        ),
        if (reportsAsync.isLoading)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x66FFFFFF),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        if (_selected != null)
          Positioned(
            left: 14,
            right: 14,
            bottom: 20,
            child: _MapBottomCard(
              report: _selected!,
              onClose: () => setState(() => _selected = null),
              onOpen: () => context.push('/warga/report/${_selected!.id}'),
            ),
          ),
      ],
    );
  }
}

class _MapBottomCard extends StatelessWidget {
  const _MapBottomCard({
    required this.report,
    required this.onClose,
    required this.onOpen,
  });

  final Report report;
  final VoidCallback onClose;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      elevation: 8,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconBox(
                icon: report.category.icon,
                color: report.category.color,
                background: report.category.background,
                size: 46,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusBadge(status: report.status),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      report.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.arrow_upward,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${report.upvoteCount} dukungan',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 18),
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
