import 'package:dio/dio.dart';
import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/features/employees/data/employee_repository_impl.dart';
import 'package:employee_management/features/employees/domain/employee_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_http_adapter.dart';
import 'employee_model_test.dart' show employeeJson;

void main() {
  late FakeHttpAdapter adapter;

  EmployeeRepositoryImpl repo(FakeHttpAdapter a) {
    adapter = a;
    return EmployeeRepositoryImpl(fakeDio(a));
  }

  final okBody = {
    'data': [employeeJson()],
    'meta': {'total': 1},
  };

  group('filter -> query params', () {
    for (final (filter, expected) in [
      (EmployeeFilter.all, <String, dynamic>{}),
      (EmployeeFilter.active, {'active': 1}),
      (EmployeeFilter.highlighted, {'highlighted': 1}),
    ]) {
      test('${filter.name} sends $expected', () async {
        await repo(FakeHttpAdapter(body: okBody)).getEmployees(filter: filter);

        expect(adapter.lastRequest!.uri.path, '/api/employees');
        expect(adapter.lastRequest!.queryParameters, expected);
      });
    }
  });

  test('sends Accept: application/json', () async {
    await repo(FakeHttpAdapter(body: okBody)).getEmployees();
    expect(adapter.lastRequest!.headers['Accept'], 'application/json');
  });

  test('parses the data list', () async {
    final result = await repo(FakeHttpAdapter(body: okBody)).getEmployees();
    expect(result.employees.single.name, 'Rahul Menon');
    expect(result.employees.single.isHighlighted, isTrue);
  });

  test('total comes from meta.total', () async {
    final result = await repo(
      FakeHttpAdapter(
        body: {
          'data': [employeeJson()],
          'meta': {'total': 42},
        },
      ),
    ).getEmployees();
    expect(result.total, 42);
  });

  test('total falls back to the list length when meta is missing', () async {
    final result = await repo(
      FakeHttpAdapter(
        body: {
          'data': [
            employeeJson(),
            employeeJson(overrides: {'id': 3}),
          ],
        },
      ),
    ).getEmployees();
    expect(result.total, 2);
  });

  test('connection error -> AppException with a friendly message', () {
    expect(
      repo(
        FakeHttpAdapter(error: DioExceptionType.connectionError),
      ).getEmployees(),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          contains('Cannot reach the server'),
        ),
      ),
    );
  });

  test('timeout -> AppException', () {
    expect(
      repo(
        FakeHttpAdapter(error: DioExceptionType.receiveTimeout),
      ).getEmployees(),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          contains('too long'),
        ),
      ),
    );
  });

  test('500 -> AppException with status code', () {
    expect(
      repo(
        FakeHttpAdapter(status: 500, body: {'message': 'Server Error'}),
      ).getEmployees(),
      throwsA(isA<AppException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test('422 -> AppException with the server validation message', () {
    expect(
      repo(
        FakeHttpAdapter(
          status: 422,
          body: {'message': 'The active field must be true or false.'},
        ),
      ).getEmployees(),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'The active field must be true or false.',
        ),
      ),
    );
  });

  test('malformed body -> AppException', () {
    expect(
      repo(FakeHttpAdapter(body: {'data': 'nope'})).getEmployees(),
      throwsA(isA<AppException>()),
    );
    expect(
      repo(
        FakeHttpAdapter(
          body: {
            'data': [
              {'id': 'not-an-int'},
            ],
          },
        ),
      ).getEmployees(),
      throwsA(isA<AppException>()),
    );
  });
}
