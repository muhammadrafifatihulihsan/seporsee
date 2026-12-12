import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// A result section with a quiet tint and an icon that identifies its purpose.
class ScanResultInsight extends StatelessWidget {
  /// Main takeaway from the selected food or product.
  const ScanResultInsight.summary(this.body, {super.key})
    : title = 'Ringkasan',
      icon = Icons.restaurant_outlined,
      tint = AppColors.softMint,
      detail = null;

  /// Practical next step using the daily journal when available.
  const ScanResultInsight.advice(this.body, {super.key})
    : title = 'Saran',
      icon = Icons.tips_and_updates_outlined,
      tint = AppColors.limeMist,
      detail = null;

  /// A plain-language explanation of how the numbers were calculated.
  const ScanResultInsight.calculation(this.body, {this.detail, super.key})
    : title = 'Catatan perhitungan',
      icon = Icons.calculate_outlined,
      tint = AppColors.canvas;

  /// Section heading.
  final String title;

  /// Section content.
  final String body;

  /// Optional detail shown underneath the calculation.
  final String? detail;

  /// Icon for the section heading.
  final IconData icon;

  /// Accent used on the icon background.
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, size: 18, color: AppColors.primaryGreen),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(header: true, child: Text(title, style: theme.titleSmall)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(body, style: theme.bodyMedium),
          if (detail case final text?) ...[
            const SizedBox(height: 8),
            Text(text, style: theme.bodySmall?.copyWith(color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }
}
