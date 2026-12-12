import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Short, actionable interpretation of the result, separate from calculation details.
class ScanResultInsight extends StatelessWidget {
  /// Displays a plain-language summary and a short next step.
  const ScanResultInsight({required this.summary, required this.suggestion, super.key});

  /// The main takeaway supported by the current result.
  final String summary;

  /// A practical next step using available context.
  final String suggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ringkasan', style: theme.titleSmall),
          const SizedBox(height: 4),
          Text(summary, style: theme.bodyMedium),
          const SizedBox(height: 12),
          Text('Saran', style: theme.titleSmall),
          const SizedBox(height: 4),
          Text(suggestion, style: theme.bodyMedium),
        ],
      ),
    );
  }
}
