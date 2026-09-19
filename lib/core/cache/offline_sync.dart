import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import 'lesson_cache.dart';

class OfflineSync {
  final ApiClient api;
  OfflineSync(this.api);

  /// Sync pending lesson completions created while offline.
  Future<int> syncPending() async {
    final pending = await LessonCache.pendingCompletions();
    if (pending.isEmpty) {
      await LessonCache.setLastSync(DateTime.now());
      return 0;
    }

    int synced = 0;
    for (final p in pending) {
      try {
        await api.post('/learning/lessons/${p['lessonId']}/complete', data: {
          'xpGain': p['xp'] ?? 0,
          'offline': true,
        });
        await LessonCache.markSynced(p['lessonId'] as String);
        synced++;
      } catch (e) {
        debugPrint('Sync failed for ${p['lessonId']}: $e');
        break;
      }
    }

    if (synced > 0) {
      await LessonCache.setLastSync(DateTime.now());
      debugPrint('✅ Synced $synced offline completions');
    }
    return synced;
  }
}
