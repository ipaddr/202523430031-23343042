import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/report_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/tabs.dart';
import '../../widgets/report/report_card.dart';

class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  bool _searching = false;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(myReportsProvider);
    final filter = ref.watch(myReportsFilterProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Laporan Saya',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _toggleSearch,
                      icon: Icon(_searching ? Icons.close : Icons.search),
                    ),
                  ],
                ),
                if (_searching) ...[
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (value) => setState(() => _query = value),
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Cari judul, alamat, atau deskripsi...',
                      prefixIcon: Icon(Icons.search, size: 20),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Builder(
                  builder: (context) {
                    final all = reportsAsync.valueOrNull ?? const [];
                    final process = all.where((r) => r.status.isActive).length;
                    final doneCount = all.length - process;
                    return Row(
                      children: [
                        FilterTab(
                          label: 'Semua',
                          count: '${all.length}',
                          selected: filter == 0,
                          onTap: () =>
                              ref.read(myReportsFilterProvider.notifier).state =
                                  0,
                        ),
                        const SizedBox(width: 7),
                        FilterTab(
                          label: 'Proses',
                          count: '$process',
                          selected: filter == 1,
                          onTap: () =>
                              ref.read(myReportsFilterProvider.notifier).state =
                                  1,
                        ),
                        const SizedBox(width: 7),
                        FilterTab(
                          label: 'Selesai',
                          count: '$doneCount',
                          selected: filter == 2,
                          onTap: () =>
                              ref.read(myReportsFilterProvider.notifier).state =
                                  2,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: reportsAsync,
              builder: (reports) {
                var filtered = switch (filter) {
                  1 => reports.where((r) => r.status.isActive).toList(),
                  2 => reports.where((r) => !r.status.isActive).toList(),
                  _ => reports,
                };
                final q = _query.trim().toLowerCase();
                if (q.isNotEmpty) {
                  filtered = filtered
                      .where(
                        (r) =>
                            r.description.toLowerCase().contains(q) ||
                            r.address.toLowerCase().contains(q),
                      )
                      .toList();
                }

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: q.isNotEmpty
                        ? Icons.search_off
                        : Icons.assignment_outlined,
                    title: q.isNotEmpty
                        ? 'Tidak ditemukan'
                        : 'Belum ada laporan',
                    message: q.isNotEmpty
                        ? 'Tidak ada laporan yang cocok dengan "$_query".'
                        : filter == 0
                        ? 'Ketuk tombol + untuk membuat laporan pertamamu.'
                        : 'Tidak ada laporan pada filter ini.',
                    actionLabel: q.isEmpty && filter == 0
                        ? 'Buat laporan'
                        : null,
                    onAction: q.isEmpty && filter == 0
                        ? () => context.push('/warga/create-report')
                        : null,
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    ref.invalidate(myReportsProvider);
                    await Future<void>.delayed(
                      const Duration(milliseconds: 400),
                    );
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final report = filtered[index];
                      return ReportCard(
                        report: report,
                        showProgress: true,
                        onTap: () => context.push('/warga/report/${report.id}'),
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
