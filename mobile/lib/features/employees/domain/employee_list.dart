import 'employee.dart';

/// One page of results from GET /employees.
/// [total] comes from the API's `meta.total`.
class EmployeeList {
  const EmployeeList({required this.employees, required this.total});

  final List<Employee> employees;
  final int total;

  bool get isEmpty => employees.isEmpty;
}
