import 'package:flutter/material.dart';
import 'package:canban/models/task.dart';

class KanbanCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onDragEnd;

  const KanbanCard({super.key, required this.task, this.onDragEnd});

  @override
  Widget build(BuildContext context) {
    return LongPressDraggable<Task>(
      data: task,
      delay: const Duration(milliseconds: 60),
      onDragEnd: (_) => onDragEnd?.call(),
      feedback: Material(
        color: Colors.transparent,
        child: _card(context, floating: true),
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: _card(context, floating: false),
      ),
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: _card(context, floating: false),
      ),
    );
  }

  Widget _card(BuildContext context, {required bool floating}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return RepaintBoundary(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.black.withValues(alpha: 0.05),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: floating ? 25 : 10,
                offset: const Offset(0, 8),
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 34,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    task.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
