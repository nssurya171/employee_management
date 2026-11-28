import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/employee_repository_impl.dart';
import '../../domain/employee_filter.dart';
import '../../domain/employee_list.dart';

class EmployeeFilterNotifier extends Notifier<EmployeeFilter> {
  @override
  EmployeeFilter build() => EmployeeFilter.all;

  void select(EmployeeFilter filter) => state = filter;
}

final employeeFilterProvider =
    NotifierProvider<EmployeeFilterNotifier, EmployeeFilter>(
      EmployeeFilterNotifier.new,
    );

/// Re-fetches from the API whenever the selected filter changes.
final employeesProvider = FutureProvider.autoDispose<EmployeeList>((ref) {
  final filter = ref.watch(employeeFilterProvider);
  return ref.watch(employeeRepositoryProvider).getEmployees(filter: filter);
});
