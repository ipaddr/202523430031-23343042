import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/report_providers.dart';

/// Shell navigasi warga: Beranda, Peta, Laporan, Profil + FAB buat laporan.
class WargaShell extends ConsumerWidget {
  const WargaShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Aktifkan listener sinkronisasi antrian offline selama sesi warga.
    final pendingOffline = ref.watch(offlineSyncProvider);

    return Scaffold(
      body: Column(
        children: [
          if (pendingOffline > 0)
            Material(
              color: AppColors.warningLight,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 16,
                        color: Color(0xFFA9690D),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$pendingOffline laporan menunggu koneksi - akan terkirim otomatis.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFA9690D),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(offlineSyncProvider.notifier).flush(),
                        child: const Text('Kirim ulang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: shell),
        ],
      ),
      floatingActionButton: shell.currentIndex <= 1
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => context.push('/warga/create-report'),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Peta',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
