import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/report_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/report/report_card.dart';

/// Kelola laporan masuk: pencarian + filter status/kategori/urgensi
/// + pagination + buka detail.
class ManageReportsScreen extends ConsumerStatefulWidget {
  const ManageReportsScreen({super.key});

  @override
  ConsumerState<ManageReportsScreen> createState() =>
      _ManageReportsScreenState();
}

class _ManageReportsScreenState extends ConsumerState<ManageReportsScreen> {
  String _query = '';
  int _visibleCount = AppConstants.pageSize;

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(allReportsProvider);
    var filtered = ref.watch(filteredManageReportsProvider);
    final statusFilter = ref.watch(manageStatusFilterProvider);
    final categoryFilter = ref.watch(manageCategoryFilterProvider);
    final urgencyFilter = ref.watch(manageUrgencyFilterProvider);

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered
          .where(
            (r) =>
                r.description.toLowerCase().contains(q) ||
                r.address.toLowerCase().contains(q) ||
                (r.reporterName ?? '').toLowerCase().contains(q),
          )
          .toList();
    }

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kelola Laporan',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                if (statusFilter != null ||
                    categoryFilter != null ||
                    urgencyFilter != null)
                  TextButton(
                    onPressed: () {
                      ref.read(manageStatusFilterProvider.notifier).state =
                          null;
                      ref.read(manageCategoryFilterProvider.notifier).state =
                          null;
                      ref.read(manageUrgencyFilterProvider.notifier).state =
                          null;
                    },
                    child: const Text('Reset filter'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Cari laporan, alamat, atau pelapor...',
                prefixIcon: Icon(Icons.search, size: 20),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _FilterDropdown<ReportStatus>(
                  label: 'Status',
                  value: statusFilter,
                  options: ReportStatus.values,
                  optionLabel: (s) => s.label,
                  onChanged: (v) =>
                      ref.read(manageStatusFilterProvider.notifier).state = v,
                ),
                const SizedBox(width: 8),
                _FilterDropdown<ReportCategory>(
                  label: 'Kategori',
                  value: categoryFilter,
                  options: ReportCategory.values,
                  optionLabel: (c) => c.label,
                  onChanged: (v) =>
                      ref.read(manageCategoryFilterProvider.notifier).state = v,
                ),
                const SizedBox(width: 8),
                _FilterDropdown<Urgency>(
                  label: 'Urgensi',
                  value: urgencyFilter,
                  options: Urgency.values,
                  optionLabel: (u) => u.label,
                  onChanged: (v) =>
                      ref.read(manageUrgencyFilterProvider.notifier).state = v,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AsyncValueView(
              value: reportsAsync,
              builder: (_) {
                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'Tidak ada laporan',
                    message:
                        'Tidak ada laporan yang cocok dengan filter atau pencarian saat ini.',
                  );
                }

                final visible = filtered.take(_visibleCount).toList();
                final hasMore = filtered.length > visible.length;

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(allReportsProvider);
                    await Future<void>.delayed(
                      const Duration(milliseconds: 400),
                    );
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: visible.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == visible.length) {
                        return Center(
                          child: TextButton.icon(
                            onPressed: () => setState(() {
                              _visibleCount += AppConstants.pageSize;
                            }),
                            icon: const Icon(Icons.expand_more, size: 18),
                            label: Text(
                              'Muat lebih banyak (${filtered.length - visible.length} lagi)',
                            ),
                          ),
                        );
                      }
                      final report = visible[index];
                      return ReportCard(
                        report: report,
                        onTap: () => context.push('/admin/report/${report.id}'),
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

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    return PopupMenuButton<T?>(
      onSelected: onChanged,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        PopupMenuItem<T?>(
          value: null,
          child: Text('Semua $label'.toLowerCase()),
        ),
        for (final option in options)
          PopupMenuItem<T?>(value: option, child: Text(optionLabel(option))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Text(
              active ? optionLabel(value as T) : label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
