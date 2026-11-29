import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../employees/data/employee_model.dart';
import '../domain/agent_answer.dart';
import '../domain/agent_repository.dart';

/// Talks only to our Laravel backend. The LLM API key lives there and
/// never reaches the app.
class AgentRepositoryImpl implements AgentRepository {
  AgentRepositoryImpl(this._dio);

  final Dio _dio;

  /// The backend may make several LLM calls per question (time budget ~45s
  /// plus one last call), so wait longer than for normal API requests.
  static const receiveTimeout = Duration(seconds: 90);

  @override
  Future<AgentAnswer> ask(String question) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/agent/ask',
        data: {'question': question},
        options: Options(receiveTimeout: receiveTimeout),
      );
      return _parse(response.data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    } on FormatException catch (e) {
      throw AppException('Unexpected response from the server.', cause: e);
    } on TypeError catch (e) {
      throw AppException('Unexpected response from the server.', cause: e);
    }
  }

  static AgentAnswer _parse(Map<String, dynamic>? body) {
    final answer = body?['answer'];
    final employees = body?['employees'];
    final toolCalls = body?['tool_calls'];
    if (answer is! String || employees is! List || toolCalls is! List) {
      throw const FormatException('Missing answer, employees or tool_calls');
    }

    final model = body?['model'];

    return AgentAnswer(
      answer: answer,
      model: model is String && model.isNotEmpty ? model : null,
      employees: employees
          .map((e) => EmployeeModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      toolCalls: toolCalls
          .map((c) => c as Map<String, dynamic>)
          .map(
            (c) => AgentToolCall(
              name: c['name'] as String,
              arguments:
                  (c['arguments'] as Map?)?.cast<String, dynamic>() ?? {},
              ok: c['ok'] as bool,
              resultCount: c['result_count'] as int?,
              error: c['error'] as String?,
            ),
          )
          .toList(growable: false),
    );
  }
}

final agentRepositoryProvider = Provider<AgentRepository>(
  (ref) => AgentRepositoryImpl(ref.watch(dioProvider)),
);
