import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/core/network/dio_client.dart';
import 'package:employee_management/features/employees/data/employee_repository_impl.dart';
import 'package:employee_management/features/employees/domain/employee_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'employee_model_test.dart' show employeeJson;

/// Answers every request with a canned response and remembers the request.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.status = 200, this.body, this.error});

  final int status;
  final Object? body;
  final DioExceptionType? error;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (error != null) {
      throw DioException(requestOptions: options, type: error!);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeAdapter adapter;

  EmployeeRepositoryImpl repo(_FakeAdapter a) {
    adapter = a;
    final dio = createDio(baseUrl: 'http://test.local/api')
      ..httpClientAdapter = a;
    return EmployeeRepositoryImpl(dio);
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
        await repo(_FakeAdapter(body: okBody)).getEmployees(filter: filter);

        expect(adapter.lastRequest!.uri.path, '/api/employees');
        expect(adapter.lastRequest!.queryParameters, expected);
      });
    }
  });

  test('sends Accept: application/json', () async {
    await repo(_FakeAdapter(body: okBody)).getEmployees();
    expect(adapter.lastRequest!.headers['Accept'], 'application/json');
  });

  test('parses the data list', () async {
    final result = await repo(_FakeAdapter(body: okBody)).getEmployees();
    expect(result.employees.single.name, 'Rahul Menon');
    expect(result.employees.single.isHighlighted, isTrue);
  });

  test('total comes from meta.total', () async {
    final result = await repo(
      _FakeAdapter(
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
      _FakeAdapter(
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
        _FakeAdapter(error: DioExceptionType.connectionError),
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
      repo(_FakeAdapter(error: DioExceptionType.receiveTimeout)).getEmployees(),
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
        _FakeAdapter(status: 500, body: {'message': 'Server Error'}),
      ).getEmployees(),
      throwsA(isA<AppException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test('422 -> AppException with the server validation message', () {
    expect(
      repo(
        _FakeAdapter(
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
      repo(_FakeAdapter(body: {'data': 'nope'})).getEmployees(),
      throwsA(isA<AppException>()),
    );
    expect(
      repo(
        _FakeAdapter(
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
