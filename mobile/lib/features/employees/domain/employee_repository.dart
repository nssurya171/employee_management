import 'employee_filter.dart';
import 'employee_list.dart';

abstract interface class EmployeeRepository {
  /// Throws [AppException] on any network or parsing failure.
  Future<EmployeeList> getEmployees({
    EmployeeFilter filter = EmployeeFilter.all,
  });
}
