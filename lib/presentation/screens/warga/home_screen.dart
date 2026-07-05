import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/notification_providers.dart';
import '../../../providers/report_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/stat_card.dart';
import '../../widgets/report/report_card.dart';

class WargaHomeScreen extends ConsumerStatefulWidget {
  const WargaHomeScreen({super.key});

  @override
  ConsumerState<WargaHomeScreen> createState() => _WargaHomeScreenState();
}

class _WargaHomeScreenState extends ConsumerState<WargaHomeScreen> {
  int _visibleCount = AppConstants.pageSize;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final myReports = ref.watch(myReportsProvider).valueOrNull ?? const [];
    final allReports = ref.watch(allReportsProvider);
    final filter = ref.watch(homeCategoryFilterProvider);
    final unread = ref.watch(unreadNotificationCountProvider);

    final processing = myReports.where((r) => r.status.isActive).length;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(allReportsProvider);
          ref.invalidate(myReportsProvider);
          await Future<void>.delayed(const Duration(milliseconds: 400));
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, ${user?.name.split(' ').first ?? 'Warga'}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Laporkan kerusakan di sekitarmu',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _NotificationButton(
                          unread: unread,
                          onPressed: () => context.push('/notifications'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            icon: Icons.assignment_outlined,
                            value: '${myReports.length}',
                            label: 'Laporan saya',
                            color: AppColors.primary,
                            onTap: () => context.go('/warga/reports'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatCard(
                            icon: Icons.autorenew,
                            value: '$processing',
                            label: 'Sedang diproses',
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const SectionHeader(title: 'Kategori sekitar'),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: CategoryFilterStrip(
                selected: filter,
                onChanged: (value) =>
                    ref.read(homeCategoryFilterProvider.notifier).state = value,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: SectionHeader(
                  title: 'Terbaru di sekitarmu',
                  trailing: TextButton(
                    onPressed: () => context.go('/warga/map'),
                    child: const Text('Lihat peta'),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
              sliver: SliverToBoxAdapter(
                child: AsyncValueView(
                  value: allReports,
                  builder: (reports) {
                    final filtered = filter == null
                        ? reports
                        : reports.where((r) => r.category == filter).toList();
                    final visible = filtered.take(_visibleCount).toList();

                    if (visible.isEmpty) {
                      return const EmptyState(
                        icon: Icons.travel_explore_outlined,
                        title: 'Belum ada laporan',
                        message:
                            'Belum ada laporan pada kategori ini. Jadilah yang pertama melapor!',
                      );
                    }
                    return Column(
                      children: [
                        for (final report in visible) ...[
                          ReportCard(
                            report: report,
                            onTap: () =>
                                context.push('/warga/report/${report.id}'),
                          ),
                          const SizedBox(height: 10),
                        ],
                        // Pagination sederhana 20 item per halaman.
                        if (filtered.length > visible.length)
                          TextButton.icon(
                            onPressed: () => setState(() {
                              _visibleCount += AppConstants.pageSize;
                            }),
                            icon: const Icon(Icons.expand_more, size: 18),
                            label: Text(
                              'Muat lebih banyak (${filtered.length - visible.length} lagi)',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.unread, required this.onPressed});

  final int unread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.softBorder),
            minimumSize: const Size(44, 44),
          ),
          onPressed: onPressed,
          icon: const Icon(Icons.notifications_none),
        ),
        if (unread > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
              ),
              child: Text(
                unread > 9 ? '9+' : '$unread',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
