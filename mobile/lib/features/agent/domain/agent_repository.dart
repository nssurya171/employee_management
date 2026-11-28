import 'agent_answer.dart';

abstract interface class AgentRepository {
  /// Mirrors the backend's validation on POST /api/agent/ask.
  static const minQuestionLength = 3;
  static const maxQuestionLength = 500;

  /// Throws [AppException] on any network or parsing failure.
  Future<AgentAnswer> ask(String question);
}
