import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../models/task.dart';

class TaskProvider extends ChangeNotifier {
  TaskProvider(this._api) {
    loadTasks();
  }
  final ApiClient _api;
  List<Task> _tasks = [];
  bool _loading = false;
  bool _loadFailed = false;

  List<Task> get tasks => _tasks;
  List<Task> get pendingTasks => _tasks.where((t) => !t.done).toList();
  bool get loading => _loading;
  bool get loadFailed => _loadFailed;

  Future<void> loadTasks() async {
    _loading = true;
    notifyListeners();
    try {
      final response = await _api.get('/tasks');
      _tasks = (response.data as List)
          .map((t) => Task.fromJson(t as Map<String, dynamic>))
          .toList();
      _loadFailed = false;
    } catch (e) {
      debugPrint('Error loading tasks: $e');
      _loadFailed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Adds the task optimistically, then rolls back if the server rejects it.
  Future<bool> addTask(String text, String priority) async {
    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      priority: priority,
      addedDate: DateTime.now().toIso8601String(),
    );
    _tasks.insert(0, task);
    notifyListeners();
    try {
      await _api.post('/tasks', data: task.toJson());
      return true;
    } catch (e) {
      debugPrint('Error saving task: $e');
      _tasks.removeWhere((t) => t.id == task.id);
      notifyListeners();
      return false;
    }
  }

  /// Toggles the task optimistically, then rolls back if the server rejects it.
  Future<bool> toggleTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return false;

    final previousDone = _tasks[index].done;
    final previousDoneDate = _tasks[index].doneDate;
    _tasks[index].done = !previousDone;
    _tasks[index].doneDate =
        _tasks[index].done ? DateTime.now().toIso8601String() : previousDoneDate;
    notifyListeners();
    try {
      await _api.put('/tasks/$id', data: {'done': _tasks[index].done});
      return true;
    } catch (e) {
      debugPrint('Error updating task: $e');
      final rollbackIndex = _tasks.indexWhere((t) => t.id == id);
      if (rollbackIndex != -1) {
        _tasks[rollbackIndex].done = previousDone;
        _tasks[rollbackIndex].doneDate = previousDoneDate;
        notifyListeners();
      }
      return false;
    }
  }

  /// Deletes the task optimistically, then restores it if the server rejects it.
  Future<bool> deleteTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return false;
    final removed = _tasks[index];
    _tasks.removeAt(index);
    notifyListeners();
    try {
      await _api.delete('/tasks/$id');
      return true;
    } catch (e) {
      debugPrint('Error deleting task: $e');
      _tasks.insert(index.clamp(0, _tasks.length), removed);
      notifyListeners();
      return false;
    }
  }
}
