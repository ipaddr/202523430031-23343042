import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

/// Badge status verifikasi GPS foto bukti petugas.
class GpsVerificationBadge extends StatelessWidget {
  const GpsVerificationBadge({
    super.key,
    required this.verified,
    this.distanceMeters,
  });

  final bool verified;
  final double? distanceMeters;

  @override
  Widget build(BuildContext context) {
    final color = verified ? AppColors.primaryDark : AppColors.danger;
    final background = verified
        ? AppColors.primaryLight
        : AppColors.dangerLight;
    final label = verified
        ? 'GPS terverifikasi${distanceMeters != null ? ' - ${Formatters.distance(distanceMeters!)}' : ''}'
        : 'GPS di luar radius${distanceMeters != null ? ' - ${Formatters.distance(distanceMeters!)}' : ''}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.gps_fixed : Icons.gps_off,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
