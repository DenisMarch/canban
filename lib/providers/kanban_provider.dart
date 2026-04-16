import 'dart:async';

import 'package:canban/models/task.dart';
import 'package:canban/service/kanban_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final apiProvider = Provider((ref) => KanbanApi());
final themeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

final kanbanProvider =
    StateNotifierProvider<KanbanNotifier, Map<int, List<Task>>>(
      (ref) => KanbanNotifier(ref.read(apiProvider)),
    );

class KanbanNotifier extends StateNotifier<Map<int, List<Task>>> {
  KanbanNotifier(this.api) : super({});

  final KanbanApi api;

  final Map<String, _FieldUpdate> _fieldUpdates = {};
  final Map<int, Map<int, int>> _lastOrder = {};
  final Set<int> _dirtyColumns = {};

  Timer? _debounce;
  bool _flushing = false;

  Future<void> load() async {
    final tasks = await api.fetchTasks();

    final map = <int, List<Task>>{};

    for (final t in tasks) {
      map.putIfAbsent(t.parentId, () => []);
      map[t.parentId]!.add(t);
    }

    for (final list in map.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }

    state = map;

    _lastOrder.clear();
    for (final entry in state.entries) {
      final parentId = entry.key;
      final list = entry.value;
      final orderMap = <int, int>{};

      for (int i = 0; i < list.length; i++) {
        orderMap[list[i].id] = i;
      }
      _lastOrder[parentId] = orderMap;
    }
  }

  void moveToColumnAtIndex({
    required Task task,
    required int newParentId,
    required int newIndex,
  }) {
    final oldParentId = _findParent(task.id);
    if (oldParentId == null) return;

    final newState = _clone();

    final oldList = List<Task>.from(newState[oldParentId] ?? []);
    final newList = oldParentId == newParentId
        ? oldList
        : List<Task>.from(newState[newParentId] ?? []);

    final idx = oldList.indexWhere((e) => e.id == task.id);
    if (idx == -1) return;

    oldList.removeAt(idx);

    final updated = task.copyWith(parentId: newParentId);

    if (oldParentId == newParentId) {
      newIndex = newIndex.clamp(0, oldList.length);
      newList.insert(newIndex, updated);
      newState[newParentId] = newList;
    } else {
      newIndex = newIndex.clamp(0, newList.length);
      newList.insert(newIndex, updated);

      newState[oldParentId] = oldList;
      newState[newParentId] = newList;

      _fieldUpdates['${task.id}::parent_id'] = _FieldUpdate(
        task.id,
        'parent_id',
        newParentId,
      );
    }

    state = newState;

    _dirtyColumns.add(oldParentId);
    if (oldParentId != newParentId) _dirtyColumns.add(newParentId);

    _schedule();
  }

  void reorderWithinColumn(int parentId, int oldIndex, int newIndex) {
    final list = List<Task>.from(state[parentId] ?? []);
    if (oldIndex == newIndex) return;

    final item = list.removeAt(oldIndex);
    newIndex = newIndex.clamp(0, list.length);
    list.insert(newIndex, item);

    state = {...state, parentId: list};

    _dirtyColumns.add(parentId);

    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _flush);
  }

  Future<void> _flush() async {
    if (_flushing) return;
    _flushing = true;

    final fields = Map<String, _FieldUpdate>.from(_fieldUpdates);
    _fieldUpdates.clear();

    final dirty = Set<int>.from(_dirtyColumns);
    _dirtyColumns.clear();

    try {
      for (final f in fields.values) {
        debugPrint('SAVE parent → task ${f.id} = ${f.value}');
        await api.save(f.id, f.field, f.value);
      }

      final snapshot = _clone();

      for (final parentId in dirty) {
        final list = snapshot[parentId] ?? [];
        if (list.isEmpty) continue;

        final prev = _lastOrder[parentId] ?? {};
        final current = <int, int>{};

        for (int i = 0; i < list.length; i++) {
          final taskId = list[i].id;
          current[taskId] = i;

          final prevIndex = prev[taskId];

          if (prevIndex == i) continue;

          if (prevIndex != null && (prevIndex - i).abs() > 1) continue;

          await api.save(taskId, "order", i);
        }

        _lastOrder[parentId] = current;
      }
    } finally {
      _flushing = false;
    }
  }

  int? _findParent(int id) {
    for (final e in state.entries) {
      if (e.value.any((t) => t.id == id)) return e.key;
    }
    return null;
  }

  Map<int, List<Task>> _clone() {
    return {for (final e in state.entries) e.key: List<Task>.from(e.value)};
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class _FieldUpdate {
  final int id;
  final String field;
  final dynamic value;

  _FieldUpdate(this.id, this.field, this.value);
}
