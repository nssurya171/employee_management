import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../agent/presentation/screens/ask_agent_screen.dart';
import '../../domain/employee_filter.dart';
import '../providers/employee_providers.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_filter_bar.dart';
import '../widgets/employee_list_skeleton.dart';
import '../widgets/list_header.dart';
import '../widgets/state_views.dart';

class EmployeeListScreen extends ConsumerWidget {
  const EmployeeListScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(employeesProvider);
      await ref.read(employeesProvider.future);
    } catch (_) {
      // The error is already in the provider state and shown by ErrorView.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(employeesProvider);
    final filter = ref.watch(employeeFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Employees')),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('open-ask-ai'),
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AskAgentScreen())),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Ask AI'),
      ),
      body: Column(
        // Default is center: a horizontal scroll view shrinks to its chips
        // and would be centered instead of lining up with the title.
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EmployeeFilterBar(),
          const HighlightLegend(),
          // Only once data is loaded (kept while pull-to-refreshing).
          ?employees.whenOrNull(
            data: (result) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: EmployeeCount(total: result.total),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _refresh(ref),
              // Filter change -> spinner; pull-to-refresh keeps the list visible.
              child: employees.when(
                loading: () => const EmployeeListSkeleton(),
                error: (error, _) => ErrorView(
                  message: error is AppException
                      ? error.message
                      : 'Something went wrong. Please try again.',
                  onRetry: () => ref.invalidate(employeesProvider),
                ),
                data: (result) => result.isEmpty
                    ? EmptyView(message: _emptyMessage(filter))
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // Room for the Ask AI button so it never covers the last card.
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: result.employees.length,
                        itemBuilder: (_, i) =>
                            EmployeeCard(employee: result.employees[i]),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _emptyMessage(EmployeeFilter filter) => switch (filter) {
    EmployeeFilter.all => 'No employees yet.',
    EmployeeFilter.active => 'No active employees.',
    EmployeeFilter.highlighted =>
      'No active employees with more than 5 years of service.',
  };
}
