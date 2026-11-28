import 'dart:async';

import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/features/employees/domain/employee.dart';
import 'package:employee_management/features/employees/domain/employee_filter.dart';
import 'package:employee_management/features/employees/domain/employee_list.dart';
import 'package:employee_management/features/employees/domain/employee_repository.dart';

Employee buildEmployee({
  int id = 1,
  String name = 'Ananya Iyer',
  String designation = 'Account Manager',
  String department = 'Sales',
  DateTime? joiningDate,
  int yearsOfService = 3,
  bool isActive = true,
  bool isHighlighted = false,
}) {
  return Employee(
    id: id,
    name: name,
    email: 'employee$id@example.com',
    designation: designation,
    department: department,
    joiningDate: joiningDate ?? DateTime(2021, 6, 15),
    yearsOfService: yearsOfService,
    isActive: isActive,
    isHighlighted: isHighlighted,
  );
}

/// In-memory repository for widget tests. Records every call's filter.
class FakeEmployeeRepository implements EmployeeRepository {
  FakeEmployeeRepository({List<Employee> employees = const []})
    : _byFilter = {for (final f in EmployeeFilter.values) f: employees};

  final Map<EmployeeFilter, List<Employee>> _byFilter;
  final List<EmployeeFilter> calls = [];

  /// When set, the next calls throw this instead of returning data.
  AppException? error;

  /// When set, returned as `total` instead of the list length (like meta.total).
  int? totalOverride;

  /// When set, calls wait for this to complete (to test the loading state).
  Completer<void>? gate;

  void setResult(EmployeeFilter filter, List<Employee> employees) =>
      _byFilter[filter] = employees;

  @override
  Future<EmployeeList> getEmployees({
    EmployeeFilter filter = EmployeeFilter.all,
  }) async {
    calls.add(filter);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    final employees = _byFilter[filter]!;
    return EmployeeList(
      employees: employees,
      total: totalOverride ?? employees.length,
    );
  }
}
