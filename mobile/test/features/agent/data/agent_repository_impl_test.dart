import 'package:dio/dio.dart';
import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/features/agent/data/agent_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_http_adapter.dart';
import '../../employees/data/employee_model_test.dart' show employeeJson;

void main() {
  late FakeHttpAdapter adapter;

  AgentRepositoryImpl repo(FakeHttpAdapter a) {
    adapter = a;
    return AgentRepositoryImpl(fakeDio(a));
  }

  // Shape returned by POST /api/agent/ask
  final okBody = {
    'answer': 'One person: Rahul Menon.',
    'employees': [employeeJson()],
    'tool_calls': [
      {
        'name': 'search_employees',
        'arguments': {'department': 'Sales', 'highlighted': true},
        'ok': true,
        'result_count': 1,
      },
      {
        'name': 'search_employees',
        'arguments': {'department': 'Marketing'},
        'ok': false,
        'error': 'Unknown department "Marketing".',
      },
      {'name': 'get_employee_stats', 'arguments': {}, 'ok': true},
    ],
    'model': 'gemini-3.5-flash-lite',
  };

  test(
    'POSTs the question to /agent/ask with a long receive timeout',
    () async {
      await repo(FakeHttpAdapter(body: okBody)).ask('Who in Sales?');

      final request = adapter.lastRequest!;
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/agent/ask');
      expect(request.data, {'question': 'Who in Sales?'});
      expect(request.receiveTimeout, AgentRepositoryImpl.receiveTimeout);
    },
  );

  test('parses answer, employees and tool calls', () async {
    final result = await repo(FakeHttpAdapter(body: okBody)).ask('q?!');

    expect(result.answer, 'One person: Rahul Menon.');
    expect(result.model, 'gemini-3.5-flash-lite');
    expect(result.employees.single.name, 'Rahul Menon');
    expect(result.employees.single.isHighlighted, isTrue);

    expect(result.toolCalls, hasLength(3));
    expect(result.toolCalls[0].arguments, {
      'department': 'Sales',
      'highlighted': true,
    });
    expect(result.toolCalls[0].resultCount, 1);
    expect(result.toolCalls[1].ok, isFalse);
    expect(result.toolCalls[1].error, contains('Marketing'));
    expect(result.toolCalls[2].arguments, isEmpty);
  });

  test('429 -> friendly rate-limit message', () {
    expect(
      repo(
        FakeHttpAdapter(status: 429, body: {'message': 'Too Many Attempts.'}),
      ).ask('q?!'),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          contains('wait a minute'),
        ),
      ),
    );
  });

  test('503 -> the backend message (AI unavailable)', () {
    expect(
      repo(
        FakeHttpAdapter(
          status: 503,
          body: {
            'message':
                'The AI assistant is unavailable right now. Please try again later.',
          },
        ),
      ).ask('q?!'),
      throwsA(
        isA<AppException>().having(
          (e) => e.message,
          'message',
          'The AI assistant is unavailable right now. Please try again later.',
        ),
      ),
    );
  });

  test('timeout and malformed body -> AppException', () {
    expect(
      repo(FakeHttpAdapter(error: DioExceptionType.receiveTimeout)).ask('q?!'),
      throwsA(isA<AppException>()),
    );
    expect(
      repo(FakeHttpAdapter(body: {'answer': 'x'})).ask('q?!'),
      throwsA(isA<AppException>()),
    );
  });

  test('model is optional', () async {
    final result = await repo(
      FakeHttpAdapter(body: {'answer': 'x', 'employees': [], 'tool_calls': []}),
    ).ask('q?!');
    expect(result.model, isNull);
  });
}
