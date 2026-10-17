import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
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
  final Map<String, bool> _storyDetailLoading = {};

  final Set<String> _storiesError = {};
  final Set<String> _vocabError = {};
  final Set<String> _storyDetailError = {};
  final Set<String> _storyLocked = {};

  bool get loadingStories => _loadingStories;
  bool get loadingVocab => _loadingVocab;

  List<Story> storiesFor(String courseId) => _storiesByCourse[courseId] ?? [];
  List<VocabularyItem> vocabFor(String courseId) =>
      _vocabByCourse[courseId] ?? [];
  StoryDetail? storyDetail(String id) => _storyDetails[id];

  bool storiesFailed(String courseId) => _storiesError.contains(courseId);
  bool vocabFailed(String courseId) => _vocabError.contains(courseId);
  bool isLoadingStoryDetail(String id) => _storyDetailLoading[id] ?? false;
  bool storyDetailFailed(String id) => _storyDetailError.contains(id);
  bool storyLocked(String id) => _storyLocked.contains(id);

  String _lang() => api.currentLang;

  /// Saves the reading check; returns null on success or a code ('STORY_CHECK_AGAIN' / 'ERROR').
  Future<String?> completeStory(String id, List<int> answers) async {
    try {
      final r = await api
          .post('/learning/stories/$id/complete', data: {'answers': answers});
      final ok = r.data is Map && r.data['completed'] == true;
      if (!ok) return 'ERROR';
      // Keep the current reader's data mounted while the result screen is
      // shown. Removing it here caused an endless loading shimmer because
      // no new detail request is scheduled after successful completion.
      final detail = _storyDetails[id];
      if (detail != null) {
        _storyDetails[id] = StoryDetail(
          id: detail.id,
          title: detail.title,
          description: detail.description,
          imageUrl: detail.imageUrl,
          audioUrl: detail.audioUrl,
          xpReward: detail.xpReward,
          lines: detail.lines,
          titleAr: detail.titleAr,
          descriptionAr: detail.descriptionAr,
          courseId: detail.courseId,
          unitId: detail.unitId,
          unitOrder: detail.unitOrder,
          imageIndex: detail.imageIndex,
          questions: detail.questions,
          completed: true,
        );
      }
      for (final list in _storiesByCourse.values) {
        for (var i = 0; i < list.length; i++) {
          if (list[i].id == id) {
            final s = list[i];
            list[i] = Story(
              id: s.id,
              courseId: s.courseId,
              unitId: s.unitId,
              title: s.title,
              description: s.description,
              imageUrl: s.imageUrl,
              difficulty: s.difficulty,
              xpReward: s.xpReward,
              orderNumber: s.orderNumber,
              titleAr: s.titleAr,
              descriptionAr: s.descriptionAr,
              unitOrder: s.unitOrder,
              imageIndex: s.imageIndex,
              available: s.available,
              completed: true,
            );
          }
        }
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.code == 'STORY_CHECK_AGAIN' ? 'STORY_CHECK_AGAIN' : 'ERROR';
    } catch (_) {
      return 'ERROR';
    }
  }

  Future<void> loadStories(String courseId, {bool force = false}) async {
    if (_storiesByCourse.containsKey(courseId) && !force) return;
    _loadingStories = true;
    _storiesError.remove(courseId);
    notifyListeners();
    try {
      // Course-scoped list with unit order, lock and completed state (same call the web app makes).
      final res = await api.get('/learning/stories', queryParams: {
        'courseId': courseId,
        'lang': _lang(),
      });
      _storiesByCourse[courseId] = (res.data as List)
          .map((j) => Story.fromJson(j as Map<String, dynamic>))
          .toList();
      _storiesError.remove(courseId);
    } catch (e) {
      debugPrint('loadStories: $e');
      _storiesError.add(courseId);
      _storiesByCourse.putIfAbsent(courseId, () => []);
    } finally {
      _loadingStories = false;
      notifyListeners();
    }
  }

  Future<StoryDetail?> loadStoryDetail(String id, {bool force = false}) async {
    if (_storyDetails.containsKey(id) && !force) return _storyDetails[id];
    _storyDetailLoading[id] = true;
    _storyDetailError.remove(id);
    notifyListeners();
    try {
      final lang = _lang();
      final res =
          await api.get('/learning/stories/$id', queryParams: {'lang': lang});
      List<dynamic>? lines;
      final body = res.data as Map<String, dynamic>;
      if (body['lines'] is! List) {
        // Live API: the lines come from their own call, translated for the reader.
        final l = await api
            .get('/learning/stories/$id/lines', queryParams: {'lang': lang});
        lines = l.data as List;
      }
      final story = StoryDetail.fromJson(body, linesJson: lines);
      _storyDetails[id] = story;
      _storyLocked.remove(id);
      return story;
    } on ApiException catch (e) {
      debugPrint('loadStoryDetail: $e');
      if (e.isForbidden) {
        _storyLocked.add(id); // earlier units not finished yet
      } else {
        _storyDetailError.add(id);
      }
      return null;
    } catch (e) {
      debugPrint('loadStoryDetail: $e');
      _storyDetailError.add(id);
      return null;
    } finally {
      _storyDetailLoading[id] = false;
      notifyListeners();
    }
  }

  Future<void> loadVocab(String courseId, {bool force = false}) async {
    if (_vocabByCourse.containsKey(courseId) && !force) return;
    _loadingVocab = true;
    _vocabError.remove(courseId);
    notifyListeners();
    try {
      final res = await api.get('/learning/courses/$courseId/vocabulary');
      _vocabByCourse[courseId] = (res.data as List)
          .map((j) => VocabularyItem.fromJson(j as Map<String, dynamic>))
          .toList();
      _vocabError.remove(courseId);
    } catch (e) {
      debugPrint('loadVocab: $e');
      _vocabError.add(courseId);
      _vocabByCourse.putIfAbsent(courseId, () => []);
    } finally {
      _loadingVocab = false;
      notifyListeners();
    }
  }
}
