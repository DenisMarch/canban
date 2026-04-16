import 'package:canban/widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:canban/models/task.dart';
import 'package:canban/providers/kanban_provider.dart';

class KanbanColumn extends ConsumerStatefulWidget {
  final int parentId;
  final List<Task> tasks;

  const KanbanColumn({super.key, required this.parentId, required this.tasks});

  @override
  ConsumerState<KanbanColumn> createState() => _KanbanColumnState();
}

class _KanbanColumnState extends ConsumerState<KanbanColumn> {
  final ValueNotifier<int?> hoveredIndexNotifier = ValueNotifier(null);
  late List<GlobalKey> _cardKeys;

  static bool _globalAcceptLocked = false;
  @override
  void initState() {
    super.initState();
    _cardKeys = List.generate(widget.tasks.length, (_) => GlobalKey());
  }

  @override
  void didUpdateWidget(covariant KanbanColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tasks.length != widget.tasks.length) {
      _cardKeys = List.generate(widget.tasks.length, (_) => GlobalKey());
    }
  }

  @override
  void dispose() {
    hoveredIndexNotifier.dispose();
    super.dispose();
  }

  String _title(int id) {
    const map = {
      318200: "Backlog",
      318201: "In Progress",
      318202: "Review",
      318203: "Done",
    };
    return map[id] ?? "Колонка";
  }

  int _dropIndexFromGlobalPosition(Offset globalPosition) {
    if (_cardKeys.isEmpty) return 0;
    for (int i = 0; i < _cardKeys.length; i++) {
      final ctx = _cardKeys[i].currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;

      final topLeft = box.localToGlobal(Offset.zero);
      final centerY = topLeft.dy + box.size.height / 2;
      if (globalPosition.dy < centerY) return i;
    }
    return widget.tasks.length;
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(kanbanProvider.notifier);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color bgTint() {
      if (widget.parentId == 318203)
        return Colors.green.withValues(alpha: isDark ? 0.06 : 0.04);
      if (widget.parentId == 318202)
        return Colors.orange.withValues(alpha: isDark ? 0.06 : 0.04);
      return Colors.transparent;
    }

    Color headerColor() {
      if (widget.parentId == 318203) return Colors.green;
      if (widget.parentId == 318202) return Colors.orange;
      return theme.colorScheme.primary;
    }

    return RepaintBoundary(
      child: Container(
        width: 340,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(
            alpha: isDark ? 0.6 : 1.0,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: 0.06,
            ),
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 30,
              offset: const Offset(0, 10),
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            ),
          ],
        ),
        child: DragTarget<Task>(
          onWillAcceptWithDetails: (_) => true,
          onMove: (details) {
            final next = _dropIndexFromGlobalPosition(details.offset);
            if (hoveredIndexNotifier.value != next) {
              hoveredIndexNotifier.value = next;
            }
          },
          onLeave: (_) => hoveredIndexNotifier.value = null,
          onAcceptWithDetails: (details) {
            final dragged = details.data;

            if (_globalAcceptLocked) {
              return;
            }
            _globalAcceptLocked = true;

            final oldIndex = widget.tasks.indexWhere((e) => e.id == dragged.id);
            final dropIndex = hoveredIndexNotifier.value ?? widget.tasks.length;

            if (oldIndex == -1) {
              notifier.moveToColumnAtIndex(
                task: dragged,
                newParentId: widget.parentId,
                newIndex: dropIndex,
              );
            } else {
              final correctedIndex = dropIndex > oldIndex
                  ? dropIndex - 1
                  : dropIndex;
              notifier.reorderWithinColumn(
                widget.parentId,
                oldIndex,
                correctedIndex,
              );
            }

            hoveredIndexNotifier.value = null;

            Future.delayed(const Duration(milliseconds: 700), () {
              if (mounted) _globalAcceptLocked = false;
            });
          },
          builder: (context, candidate, rejected) {
            final isHover = candidate.isNotEmpty;

            return Container(
              decoration: BoxDecoration(
                color: isHover
                    ? theme.colorScheme.primary.withValues(alpha: 0.06)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isHover
                      ? theme.colorScheme.primary.withValues(alpha: 0.35)
                      : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: bgTint(),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Row(
                        children: [
                          Text(
                            _title(widget.parentId),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: headerColor(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: headerColor().withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              "${widget.tasks.length}",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: headerColor(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ValueListenableBuilder<int?>(
                        valueListenable: hoveredIndexNotifier,
                        builder: (_, hoveredIndex, __) {
                          return ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                            itemCount: widget.tasks.length + 1,
                            itemBuilder: (context, index) {
                              if (index == widget.tasks.length) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 120),
                                  height: hoveredIndex == index ? 14 : 0,
                                  margin: EdgeInsets.only(
                                    bottom: hoveredIndex == index ? 6 : 0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.18,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                );
                              }

                              final task = widget.tasks[index];
                              return Column(
                                children: [
                                  if (hoveredIndex == index)
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 120,
                                      ),
                                      height: 14,
                                      margin: const EdgeInsets.only(bottom: 6),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  KeyedSubtree(
                                    key: _cardKeys[index],
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: KanbanCard(
                                        task: task,
                                        onDragEnd: () =>
                                            hoveredIndexNotifier.value = null,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
