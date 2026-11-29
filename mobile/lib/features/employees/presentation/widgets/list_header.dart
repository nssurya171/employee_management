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
          // Same star as the "5+ yrs" tag on highlighted cards.
          const Icon(
            Icons.star_rounded,
            size: 16,
            color: AppColors.highlightTag,
          ),
          const SizedBox(width: 6),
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
