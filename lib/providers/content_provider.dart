import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../models/story.dart';
import '../models/vocabulary.dart';

class ContentProvider extends ChangeNotifier {
  ContentProvider(this.api);
  final ApiClient api;

  // Stories cache per course
  final Map<String, List<Story>> _storiesByCourse = {};
  final Map<String, StoryDetail> _storyDetails = {};

  // Vocabulary cache per course
  final Map<String, List<VocabularyItem>> _vocabByCourse = {};

  bool _loadingStories = false;
  bool _loadingVocab = false;

  bool get loadingStories => _loadingStories;
  bool get loadingVocab => _loadingVocab;

  List<Story> storiesFor(String courseId) => _storiesByCourse[courseId] ?? [];
  List<VocabularyItem> vocabFor(String courseId) =>
      _vocabByCourse[courseId] ?? [];
  StoryDetail? storyDetail(String id) => _storyDetails[id];

  Future<void> loadStories(String courseId, {bool force = false}) async {
    if (_storiesByCourse.containsKey(courseId) && !force) return;
    _loadingStories = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/courses/$courseId/stories');
      _storiesByCourse[courseId] = (res.data as List)
          .map((j) => Story.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadStories: $e');
      _storiesByCourse[courseId] = [];
    } finally {
      _loadingStories = false;
      notifyListeners();
    }
  }

  Future<StoryDetail?> loadStoryDetail(String id, {bool force = false}) async {
    if (_storyDetails.containsKey(id) && !force) return _storyDetails[id];
    try {
      final res = await api.get('/learning/stories/$id');
      final story = StoryDetail.fromJson(res.data as Map<String, dynamic>);
      _storyDetails[id] = story;
      notifyListeners();
      return story;
    } catch (e) {
      debugPrint('loadStoryDetail: $e');
      return null;
    }
  }

  Future<void> loadVocab(String courseId, {bool force = false}) async {
    if (_vocabByCourse.containsKey(courseId) && !force) return;
    _loadingVocab = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/courses/$courseId/vocabulary');
      _vocabByCourse[courseId] = (res.data as List)
          .map((j) => VocabularyItem.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadVocab: $e');
      _vocabByCourse[courseId] = [];
    } finally {
      _loadingVocab = false;
      notifyListeners();
    }
  }
}
