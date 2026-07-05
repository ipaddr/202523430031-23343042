import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Pilihan progres pengerjaan 0/25/50/75/100%.
class ProgressSelector extends StatelessWidget {
  const ProgressSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final bool enabled;

  static const steps = [0, 25, 50, 75, 100];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final step in steps) ...[
              Expanded(
                child: InkWell(
                  onTap: enabled ? () => onChanged(step) : null,
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 44,
                    decoration: BoxDecoration(
                      color: value == step
                          ? AppColors.primary
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: value == step
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$step%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: value == step
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (step != steps.last) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: value / 100,
            minHeight: 7,
            backgroundColor: AppColors.skeleton,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
