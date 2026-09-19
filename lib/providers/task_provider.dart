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

  List<Task> get tasks => _tasks;
  List<Task> get pendingTasks => _tasks.where((t) => !t.done).toList();
  bool get loading => _loading;

  Future<void> loadTasks() async {
    _loading = true;
    notifyListeners();
    try {
      final response = await _api.get('/tasks');
      _tasks = (response.data as List).map((t) => Task.fromJson(t)).toList();
    } catch (e) {
      print('Error loading tasks: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addTask(String text, String priority) async {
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
    } catch (e) {
      print('Error saving task: $e');
    }
  }

  Future<void> toggleTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _tasks[index].done = !_tasks[index].done;
      if (_tasks[index].done) {
        _tasks[index].doneDate = DateTime.now().toIso8601String();
      }
      notifyListeners();
      try {
        await _api.put('/tasks/$id', data: {'done': _tasks[index].done});
      } catch (e) {
        print('Error updating task: $e');
      }
    }
  }

  Future<void> deleteTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
    try {
      await _api.delete('/tasks/$id');
    } catch (e) {
      print('Error deleting task: $e');
    }
  }
}
