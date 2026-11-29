import 'package:flutter/material.dart';

import '../../../employees/presentation/widgets/employee_card.dart';
import '../../domain/agent_answer.dart';

/// The answer text, the matching employees (same cards as the list, so
/// highlighted ones are green), and which tools were used.
class AgentAnswerView extends StatelessWidget {
  const AgentAnswerView({super.key, required this.answer, this.question});

  final AgentAnswer answer;

  /// Shown as the user's chat bubble above the answer.
  final String? question;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = answer.employees.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (question != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                key: const ValueKey('agent-question-bubble'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Text(
                  question!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            key: const ValueKey('agent-answer'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Answer',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (answer.model != null)
                        Expanded(
                          child: Text(
                            answer.model!,
                            key: const ValueKey('agent-model'),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    answer.answer,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (count > 0) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Text(
              'Matching employees ($count)',
              style: theme.textTheme.titleSmall,
            ),
          ),
          for (final employee in answer.employees)
            EmployeeCard(employee: employee),
        ],
        if (answer.toolCalls.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _ToolCallsPanel(toolCalls: answer.toolCalls),
          ),
      ],
    );
  }
}

class _ToolCallsPanel extends StatelessWidget {
  const _ToolCallsPanel({required this.toolCalls});

  final List<AgentToolCall> toolCalls;

  static String describe(AgentToolCall call) {
    final args = call.arguments.entries
        .map((e) => '${e.key}: ${e.value}')
        .join(', ');
    final outcome = call.ok
        ? (call.resultCount != null ? ' → ${call.resultCount} found' : '')
        : ' → ${call.error ?? 'failed'}';
    return '${call.name}($args)$outcome';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      key: const ValueKey('agent-tool-calls'),
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(
        'How this was answered (${toolCalls.length} '
        '${toolCalls.length == 1 ? 'step' : 'steps'})',
        style: theme.textTheme.bodyMedium,
      ),
      children: [
        for (final call in toolCalls)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  call.ok ? Icons.check_circle_outline : Icons.error_outline,
                  size: 16,
                  color: call.ok
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    describe(call),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
