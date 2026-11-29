import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/agent_repository.dart';
import '../providers/agent_providers.dart';
import '../widgets/agent_answer_view.dart';

class AskAgentScreen extends ConsumerStatefulWidget {
  const AskAgentScreen({super.key});

  static const suggestions = [
    'Who in Sales has more than 5 years and is active?',
    'How many employees are highlighted?',
    'Which department has the most active employees?',
  ];

  @override
  ConsumerState<AskAgentScreen> createState() => _AskAgentScreenState();
}

class _AskAgentScreenState extends ConsumerState<AskAgentScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {})); // enable/disable Ask
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canAsk =>
      _controller.text.trim().length >= AgentRepository.minQuestionLength &&
      !ref.read(askAgentProvider).isLoading;

  void _ask([String? question]) {
    if (question != null) _controller.text = question;
    if (!_canAsk) return;
    FocusScope.of(context).unfocus();
    final text = _controller.text;
    // The question moves into the chat bubble; clear the box for the next one.
    _controller.clear();
    ref.read(askAgentProvider.notifier).ask(text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(askAgentProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ask AI')),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const ValueKey('agent-question-field'),
              controller: _controller,
              enabled: !state.isLoading,
              minLines: 1,
              maxLines: 4,
              maxLength: AgentRepository.maxQuestionLength,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              decoration: const InputDecoration(
                labelText: 'Ask about employees',
                hintText: 'e.g. Who in Sales has more than 5 years?',
                prefixIcon: Icon(Icons.chat_outlined),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const ValueKey('agent-ask-button'),
                onPressed: _canAsk ? _ask : null,
                icon: const Icon(Icons.send),
                label: const Text('Ask'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...switch (state) {
            AsyncLoading() => [const _Thinking()],
            AsyncError(:final error) => [
              _InlineError(
                message: error is AppException
                    ? error.message
                    : 'Something went wrong. Please try again.',
                onRetry: () => ref.read(askAgentProvider.notifier).retry(),
              ),
            ],
            AsyncData(value: final answer?) => [
              AgentAnswerView(
                answer: answer,
                question: ref.read(askAgentProvider.notifier).lastQuestion,
              ),
            ],
            AsyncData() => [
              const _Welcome(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text('Try asking', style: theme.textTheme.titleSmall),
              ),
              // Full-width rows: long questions wrap instead of being cut off.
              for (final s in AskAgentScreen.suggestions)
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(s),
                    trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onTap: () => _ask(s),
                  ),
                ),
            ],
          },
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.auto_awesome,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ask about your team',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'I can look up employees, filter by department or '
                      'status, and give headcount stats. I can only read '
                      'data, not change it.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Thinking… this can take a few seconds.'),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        key: const ValueKey('agent-error'),
        margin: EdgeInsets.zero,
        color: theme.colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
