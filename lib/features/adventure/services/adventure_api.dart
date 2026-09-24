import '../../../core/api/api_client.dart';

class AdventureApi {
  AdventureApi(this.api);
  final ApiClient api;

  Future<Map<String, dynamic>?> myAvatar() async {
    final r = await api.get('/adventure/avatars/me');
    if (r.data == null) return null;
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> listBases() async {
    final r = await api.get('/adventure/avatars/bases');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> selectBase(String baseId) async {
    final r = await api.post(
      '/adventure/avatars/select',
      data: {'base_id': baseId},
    );
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> listAllCosmetics() async {
    final r = await api.get('/adventure/avatars/cosmetics');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> buyCosmetic(String cosmeticId) async {
    final r = await api.post(
      '/adventure/avatars/buy',
      data: {'cosmetic_id': cosmeticId},
    );
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> equipAvatar(Map<String, dynamic> body) async {
    final r = await api.put('/adventure/avatars/equip', data: body);
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> getProgress() async {
    final r = await api.get('/adventure/progress');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> advance(String lessonId, double score) async {
    final r = await api.post('/adventure/progress/advance', data: {
      'lesson_id': lessonId,
      'score': score,
    });
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> worldTree() async {
    final r = await api.get('/adventure/world-tree');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> getBookTree(String bookId) async {
    final r = await api.get('/adventure/books/$bookId/gates');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> getGates(String bookId) async {
    final tree = await getBookTree(bookId);
    final raw = tree['gates'];
    if (raw is List) {
      return List<Map<String, dynamic>>.from(raw);
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> listQuests() async {
    final r = await api.get('/adventure/quests');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> claimQuest(String id) async {
    final r = await api.post('/adventure/quests/$id/claim');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> getInventory() async {
    final r = await api.get('/adventure/inventory');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<List<Map<String, dynamic>>> getPassport() async {
    final r = await api.get('/adventure/passport');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> getGate(String lessonId) async {
    final r = await api.get('/adventure/gate/$lessonId');
    return Map<String, dynamic>.from(r.data as Map);
  }

  /// Read live hearts + max. `hearts_max` is admin-configurable on the
  /// backend; the frontend just reads it.
  Future<Map<String, dynamic>> hearts() async {
    try {
      final r = await api.get('/adventure/hearts');
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return const {'hearts': 0, 'hearts_max': 5};
    }
  }

  /// Consume a heart — called on every wrong answer in the arcade games.
  /// Returns the fresh count from the server so the HUD can update.
  Future<int?> loseHeart({int amount = 1}) async {
    try {
      final r = await api.post(
        '/adventure/hearts/lose',
        data: {'amount': amount},
      );
      final map = Map<String, dynamic>.from(r.data as Map);
      return (map['hearts'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

}
