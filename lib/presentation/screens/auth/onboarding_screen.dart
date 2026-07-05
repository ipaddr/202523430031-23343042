import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/auth_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/info_card.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = [
    _OnboardingData(
      icon: Icons.photo_camera_outlined,
      chipIcon: Icons.auto_awesome,
      chipLabel: 'AI: Jalan Rusak 92%',
      chipColor: AppColors.purple,
      title: 'Potret, kirim, beres',
      description:
          'Temukan kerusakan fasilitas umum? Cukup foto, lokasi terdeteksi otomatis dan AI meneruskannya ke dinas yang tepat.',
      cta: 'Lanjut',
    ),
    _OnboardingData(
      icon: Icons.location_on_outlined,
      chipIcon: Icons.autorenew,
      chipLabel: 'Dikerjakan 50%',
      chipColor: AppColors.warning,
      title: 'Pantau sampai tuntas',
      description:
          'Ikuti laporanmu lewat peta dan timeline status, dari diterima, dikerjakan, sampai selesai diperbaiki.',
      cta: 'Lanjut',
    ),
    _OnboardingData(
      icon: Icons.notifications_none,
      chipIcon: Icons.check,
      chipLabel: 'Perbaikan selesai',
      chipColor: AppColors.primaryDark,
      title: 'Kabar langsung ke genggaman',
      description:
          'Dapat notifikasi tiap ada perkembangan, lalu konfirmasi hasilnya. Suaramu yang menutup laporan.',
      cta: 'Mulai sekarang',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.prefOnboardingDone, true);
    ref.read(onboardingDoneProvider.notifier).state = true;
  }

  void _continue() {
    if (_page == _slides.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _BrandMark(),
                  TextButton(
                    onPressed: _finish,
                    child: Text(
                      _page == _slides.length - 1 ? 'Masuk' : 'Lewati',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (value) => setState(() => _page = value),
                itemCount: _slides.length,
                itemBuilder: (context, index) =>
                    _OnboardingSlide(data: _slides[index]),
              ),
            ),
            _PageDots(length: _slides.length, selected: _page),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              child: PrimaryButton(
                label: _slides[_page].cta,
                onPressed: _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingData {
  const _OnboardingData({
    required this.icon,
    required this.chipIcon,
    required this.chipLabel,
    required this.chipColor,
    required this.title,
    required this.description,
    required this.cta,
  });

  final IconData icon;
  final IconData chipIcon;
  final String chipLabel;
  final Color chipColor;
  final String title;
  final String description;
  final String cta;
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data});

  final _OnboardingData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
      child: Column(
        children: [
          const Spacer(),
          SizedBox(
            width: 230,
            height: 230,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const Positioned(
                  top: 22,
                  right: 4,
                  child: _MiniPin(
                    color: AppColors.warning,
                    icon: Icons.lightbulb_outline,
                  ),
                ),
                const Positioned(
                  bottom: 28,
                  left: 2,
                  child: _MiniPin(
                    color: AppColors.danger,
                    icon: Icons.add_road,
                  ),
                ),
                Center(
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 32,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Icon(data.icon, size: 62, color: AppColors.primary),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: -2,
                  child: InfoPill(
                    icon: data.chipIcon,
                    label: data.chipLabel,
                    color: data.chipColor,
                    background: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 58),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _MiniPin extends StatelessWidget {
  const _MiniPin({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, size: 18, color: Colors.white),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.campaign_outlined,
            size: 16,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'LaporinAja',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.length, required this.selected});

  final int length;
  final int selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (index) {
        final active = index == selected;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: active ? 20 : 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : const Color(0xFFD6D4CA),
            borderRadius: BorderRadius.circular(99),
          ),
        );
      }),
    );
  }
}
