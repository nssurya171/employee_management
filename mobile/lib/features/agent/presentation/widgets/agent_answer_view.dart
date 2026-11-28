import 'package:flutter/material.dart';

import '../../../employees/presentation/widgets/employee_card.dart';
import '../../domain/agent_answer.dart';

/// The answer text, the matching employees (same cards as the list, so
/// highlighted ones are green), and which tools were used.
class AgentAnswerView extends StatelessWidget {
  const AgentAnswerView({super.key, required this.answer});

  final AgentAnswer answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = answer.employees.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            key: const ValueKey('agent-answer'),
            margin: EdgeInsets.zero,
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 20,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SelectableText(
                      answer.answer,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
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
