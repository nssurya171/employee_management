import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

const _inset = EdgeInsets.symmetric(
  horizontal: NavigationToolbar.kMiddleSpacing,
);

/// Explains what the green cards mean. Wording mirrors the backend rule.
class HighlightLegend extends StatelessWidget {
  const HighlightLegend({super.key});

  static const text = 'Highlighted = active and more than 5 years of service';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: _inset,
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.highlightBackground,
              border: Border.all(color: AppColors.highlightBorder, width: 1.5),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Showing X employees", where X is the API's meta.total.
class EmployeeCount extends StatelessWidget {
  const EmployeeCount({super.key, required this.total});

  final int total;

  static String label(int total) =>
      'Showing $total ${total == 1 ? 'employee' : 'employees'}';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _inset,
      child: Text(label(total), style: Theme.of(context).textTheme.labelLarge),
    );
  }
}
