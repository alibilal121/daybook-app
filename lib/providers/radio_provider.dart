import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/radio.dart';

class RadioProvider extends ChangeNotifier {
  final ApiClient api;

  RadioProvider(this.api);

  List<RadioEpisode> _episodes = [];
  final Map<String, RadioDetail> _details = {};
  bool _loading = false;
  bool _episodesError = false;

  List<RadioEpisode> get episodes => _episodes;
  bool get loading => _loading;
  bool get episodesFailed => _episodesError;

  RadioDetail? detailFor(String id) => _details[id];

  Future<void> loadEpisodes({bool force = false}) async {
    if (_episodes.isNotEmpty && !force) return;
    _loading = true;
    _episodesError = false;
    notifyListeners();
    try {
      final res = await api.get('/learning/radio/episodes');
      _episodes = (res.data as List)
          .map((j) => RadioEpisode.fromJson(j as Map<String, dynamic>))
          .toList();
      _episodesError = false;
    } catch (e) {
      debugPrint('loadEpisodes: $e');
      _episodesError = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<RadioDetail?> loadDetail(String id, {bool force = false}) async {
    if (_details.containsKey(id) && !force) return _details[id];
    try {
      final res = await api.get('/learning/radio/episodes/$id');
      final d = RadioDetail.fromJson(res.data as Map<String, dynamic>);
      _details[id] = d;
      notifyListeners();
      return d;
    } catch (e) {
      debugPrint('loadDetail: $e');
      return null;
    }
  }

  Future<void> saveProgress(String episodeId, int lastLineIndex) async {
    try {
      await api.post('/learning/radio/episodes/$episodeId/progress', data: {
        'lastLineIndex': lastLineIndex,
      });
    } catch (e) {
      debugPrint('saveProgress: $e');
    }
  }

  Future<int> complete(String episodeId) async {
    try {
      final res = await api.post(
        '/learning/radio/episodes/$episodeId/complete',
        data: {},
      );
      await loadEpisodes(force: true);
      await loadDetail(episodeId, force: true);
      return (res.data['xpGained'] as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('complete: $e');
      return 0;
    }
  }
}
