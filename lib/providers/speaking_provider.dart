import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/speaking.dart';

class SpeakingProvider extends ChangeNotifier {
  final ApiClient api;

  SpeakingProvider(this.api);

  List<SpeakingPrompt> _prompts = [];
  List<SpeakingSubmission> _submissions = [];
  bool _loading = false;

  List<SpeakingPrompt> get prompts => _prompts;
  List<SpeakingSubmission> get submissions => _submissions;
  bool get loading => _loading;

  Future<void> loadPrompts({bool force = false}) async {
    if (_prompts.isNotEmpty && !force) return;
    _loading = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/speaking/prompts');
      _prompts = (res.data as List)
          .map((j) => SpeakingPrompt.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadPrompts: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<SpeakingPrompt?> getPrompt(String id) async {
    try {
      final res = await api.get('/learning/speaking/prompts/$id');
      return SpeakingPrompt.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('getPrompt: $e');
      return null;
    }
  }

  Future<bool> submitRecording({
    required String promptId,
    required String audioUrl,
    required int durationMs,
  }) async {
    try {
      await api.post('/learning/speaking/submissions', data: {
        'audioUrl': audioUrl,
        'durationMs': durationMs,
      });
      await loadPrompts(force: true);
      return true;
    } catch (e) {
      debugPrint('submitRecording: $e');
      return false;
    }
  }

  Future<void> loadSubmissionsForPrompt(String promptId) async {
    try {
      final res = await api.get('/learning/speaking/submissions');
      _submissions = (res.data as List)
          .map((j) => SpeakingSubmission.fromJson(j as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('loadSubmissions: $e');
    }
  }

  Future<void> loadAllMySubmissions() async {
    try {
      final res = await api.get('/learning/speaking/submissions');
      _submissions = (res.data as List)
          .map((j) => SpeakingSubmission.fromJson(j as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('loadAllMySubmissions: $e');
    }
  }
}
