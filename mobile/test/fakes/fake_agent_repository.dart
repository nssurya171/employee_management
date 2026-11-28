import 'dart:async';

import 'package:employee_management/core/error/app_exception.dart';
import 'package:employee_management/features/agent/domain/agent_answer.dart';
import 'package:employee_management/features/agent/domain/agent_repository.dart';

/// In-memory agent for widget tests. Records every question.
class FakeAgentRepository implements AgentRepository {
  FakeAgentRepository({this.answer});

  AgentAnswer? answer;
  AppException? error;
  Completer<void>? gate;
  final List<String> questions = [];

  @override
  Future<AgentAnswer> ask(String question) async {
    questions.add(question);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return answer!;
  }
}
