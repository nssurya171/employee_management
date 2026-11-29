import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/employee_filter.dart';
import '../providers/employee_providers.dart';

class EmployeeFilterBar extends ConsumerWidget {
  const EmployeeFilterBar({super.key});

  static const _icons = {
    EmployeeFilter.all: Icons.groups_outlined,
    EmployeeFilter.active: Icons.check_circle_outline,
    EmployeeFilter.highlighted: Icons.star_outline_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(employeeFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Same inset as the AppBar title, so the chips line up with it.
      padding: const EdgeInsets.symmetric(
        horizontal: NavigationToolbar.kMiddleSpacing,
        vertical: 8,
      ),
      child: Row(
        children: [
          for (final filter in EmployeeFilter.values) ...[
            ChoiceChip(
              key: ValueKey('filter-${filter.name}'),
              avatar: Icon(_icons[filter], size: 18),
              label: Text(filter.label),
              selected: filter == selected,
              onSelected: (_) =>
                  ref.read(employeeFilterProvider.notifier).select(filter),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
