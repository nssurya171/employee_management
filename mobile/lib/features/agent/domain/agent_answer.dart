import '../../employees/domain/employee.dart';

/// One tool the backend agent ran while answering (for transparency/debugging).
class AgentToolCall {
  const AgentToolCall({
    required this.name,
    required this.arguments,
    required this.ok,
    this.resultCount,
    this.error,
  });

  final String name;
  final Map<String, dynamic> arguments;
  final bool ok;
  final int? resultCount;
  final String? error;
}

class AgentAnswer {
  const AgentAnswer({
    required this.answer,
    required this.employees,
    required this.toolCalls,
    this.model,
  });

  final String answer;

  /// The LLM that produced the answer (may be a fallback model).
  final String? model;

  /// Employees that match the answer, with is_highlighted from the backend.
  final List<Employee> employees;
  final List<AgentToolCall> toolCalls;
}
