import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/employee_filter.dart';
import '../domain/employee_list.dart';
import '../domain/employee_repository.dart';
import 'employee_model.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  EmployeeRepositoryImpl(this._dio);

  final Dio _dio;

  /// Filters are applied by the API, not in the app.
  static Map<String, dynamic> queryFor(EmployeeFilter filter) =>
      switch (filter) {
        EmployeeFilter.all => const {},
        EmployeeFilter.active => const {'active': 1},
        EmployeeFilter.highlighted => const {'highlighted': 1},
      };

  @override
  Future<EmployeeList> getEmployees({
    EmployeeFilter filter = EmployeeFilter.all,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/employees',
        queryParameters: queryFor(filter),
      );

      final body = response.data;
      final data = body?['data'];
      if (data is! List) {
        throw const FormatException('Response has no "data" list');
      }

      final employees = data
          .map((item) => EmployeeModel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);

      final meta = body?['meta'];
      final total = meta is Map<String, dynamic> ? meta['total'] : null;

      return EmployeeList(
        employees: employees,
        // meta.total is the API's count; fall back to the list length so a
        // missing meta never hides the list.
        total: total is int ? total : employees.length,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    } on FormatException catch (e) {
      throw AppException('Unexpected response from the server.', cause: e);
    } on TypeError catch (e) {
      throw AppException('Unexpected response from the server.', cause: e);
    }
  }
}

final employeeRepositoryProvider = Provider<EmployeeRepository>(
  (ref) => EmployeeRepositoryImpl(ref.watch(dioProvider)),
);
