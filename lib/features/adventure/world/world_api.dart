import '../../../core/api/api_client.dart';

/// Client for the /adventure/* endpoints the world screen reads.
/// Mirrors the fetches in AdventureWorld.jsx lines 147, 291-295, 327, 349.
class AdventureWorldApi {
  AdventureWorldApi(this.api);
  final ApiClient api;

  /// Full tree: locations, gates, current position.
  Future<Map<String, dynamic>> worldTree() async {
    final r = await api.get('/adventure/world-tree');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> locations() async {
    final r = await api.get('/adventure/locations');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> progress() async {
    final r = await api.get('/adventure/progress');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>?> me() async {
    try {
      final r = await api.get('/adventure/avatars/me');
      if (r.data == null) return null;
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> bases() async {
    try {
      final r = await api.get('/adventure/avatars/bases');
      return List<Map<String, dynamic>>.from(r.data as List);
    } catch (_) {
      return const [];
    }
  }

  /// Equipped cosmetics lookup — needed so the world rider matches
  /// the one shown on Avatar Customize. Same endpoint React uses.
  Future<List<Map<String, dynamic>>> listCosmetics() async {
    try {
      final r = await api.get('/adventure/avatars/cosmetics');
      return List<Map<String, dynamic>>.from(r.data as List);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> hearts() async {
    try {
      final r = await api.get('/adventure/hearts');
      return Map<String, dynamic>.from(r.data as Map);
    } catch (_) {
      return const {'hearts': 0, 'max': 5};
    }
  }

  Future<List<Map<String, dynamic>>> quests() async {
    try {
      final r = await api.get('/adventure/quests');
      return List<Map<String, dynamic>>.from(r.data as List);
    } catch (_) {
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> inventory() async {
    try {
      final r = await api.get('/adventure/inventory');
      return List<Map<String, dynamic>>.from(r.data as List);
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> selectAvatar({
    required String baseCode,
    String? baseId,
  }) async {
    final r = await api.post('/adventure/avatars/select', data: {
      'base_code': baseCode,
      if (baseId != null) 'base_id': baseId,
    });
    return Map<String, dynamic>.from(r.data as Map);
  }

  /// Book-specific tree — used when the user has chosen a focus material.
  Future<Map<String, dynamic>> bookTree(String bookId) async {
    final r = await api.get('/adventure/books/$bookId/tree');
    return Map<String, dynamic>.from(r.data as Map);
  }
}
