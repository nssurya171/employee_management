import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/agent_repository_impl.dart';
import '../../domain/agent_answer.dart';

/// State of the Ask AI screen:
///   AsyncData(null)   -> nothing asked yet
///   AsyncLoading      -> waiting for the backend
///   AsyncData(answer) -> answered
///   AsyncError        -> failed (screen offers Retry)
class AskAgentNotifier extends Notifier<AsyncValue<AgentAnswer?>> {
  String? _lastQuestion;

  String? get lastQuestion => _lastQuestion;

  @override
  AsyncValue<AgentAnswer?> build() => const AsyncData(null);

  Future<void> ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || state.isLoading) return;

    _lastQuestion = trimmed;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(agentRepositoryProvider).ask(trimmed),
    );
    // The user may have left the screen while waiting.
    if (ref.mounted) state = result;
  }

  Future<void> retry() async {
    final question = _lastQuestion;
    if (question != null) await ask(question);
  }
}

/// autoDispose: leaving the screen clears the conversation.
final askAgentProvider =
    NotifierProvider.autoDispose<AskAgentNotifier, AsyncValue<AgentAnswer?>>(
      AskAgentNotifier.new,
    );
