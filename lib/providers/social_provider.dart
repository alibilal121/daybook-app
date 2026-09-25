import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../models/social.dart';

class SocialProvider extends ChangeNotifier {
  final ApiClient api;
  SocialProvider(this.api);

  List<Friend> _friends = [];
  List<FriendRequest> _incoming = [];
  List<FriendRequest> _outgoing = [];
  List<SocialActivity> _feed = [];
  SocialStats _stats =
      SocialStats(friends: 0, incomingRequests: 0, outgoingRequests: 0);

  bool _loading = false;
  String? _error;

  List<Friend> get friends => _friends;
  List<FriendRequest> get incomingRequests => _incoming;
  List<FriendRequest> get outgoingRequests => _outgoing;
  List<SocialActivity> get feed => _feed;
  SocialStats get stats => _stats;
  bool get loading => _loading;
  String? get error => _error;

  // Cache window — re-fetching the same 4 endpoints every time a
  // social screen opens blew through the server rate limit. 30s is
  // long enough that the 3 social screens share one fetch, short
  // enough that pull-to-refresh always feels fresh.
  DateTime? _lastFetched;
  static const _cacheWindow = Duration(seconds: 30);

  Future<void> loadAll({bool force = false}) async {
    if (_loading) return; // in-flight guard: prevent double-fire
    if (!force && _lastFetched != null &&
        DateTime.now().difference(_lastFetched!) < _cacheWindow) {
      return; // cached, still fresh
    }
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        api.get('/social/friends'),
        api.get('/social/requests'),
        api.get('/social/stats'),
        api.get('/social/feed?limit=30'),
      ]);
      _lastFetched = DateTime.now();

      _friends = (results[0].data as List)
          .map((j) => Friend.fromJson(j as Map<String, dynamic>))
          .toList();

      final reqData = results[1].data as Map<String, dynamic>;
      _incoming = (reqData['incoming'] as List)
          .map((j) => FriendRequest.fromJson(j as Map<String, dynamic>))
          .toList();
      _outgoing = (reqData['outgoing'] as List)
          .map((j) => FriendRequest.fromJson(j as Map<String, dynamic>))
          .toList();

      _stats = SocialStats.fromJson(results[2].data as Map<String, dynamic>);

      _feed = (results[3].data as List)
          .map((j) => SocialActivity.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = e.toString();
      debugPrint('SocialProvider loadAll: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<List<SearchResult>> searchUsers(String query) async {
    if (query.trim().length < 2) return [];
    try {
      final res =
          await api.get('/social/search?q=${Uri.encodeComponent(query)}');
      return (res.data as List)
          .map((j) => SearchResult.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('searchUsers: $e');
      return [];
    }
  }

  Future<UserProfile?> loadUserProfile(int userId) async {
    try {
      final res = await api.get('/social/user/$userId');
      return UserProfile.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('loadUserProfile: $e');
      return null;
    }
  }

  Future<bool> sendRequest(int toUserId, {String? message}) async {
    try {
      await api.post('/social/requests', data: {
        'toUserId': toUserId,
        if (message != null && message.isNotEmpty) 'message': message,
      });
      await loadAll(force: true);
      return true;
    } catch (e) {
      debugPrint('sendRequest: $e');
      return false;
    }
  }

  Future<bool> acceptRequest(int requestId) async {
    try {
      await api.post('/social/requests/$requestId/accept');
      await loadAll(force: true);
      return true;
    } catch (e) {
      debugPrint('acceptRequest: $e');
      return false;
    }
  }

  Future<bool> rejectRequest(int requestId) async {
    try {
      await api.post('/social/requests/$requestId/reject');
      await loadAll(force: true);
      return true;
    } catch (e) {
      debugPrint('rejectRequest: $e');
      return false;
    }
  }

  Future<bool> cancelRequest(int requestId) async {
    try {
      await api.delete('/social/requests/$requestId');
      await loadAll(force: true);
      return true;
    } catch (e) {
      debugPrint('cancelRequest: $e');
      return false;
    }
  }

  Future<bool> removeFriend(int friendId) async {
    try {
      await api.delete('/social/friends/$friendId');
      await loadAll(force: true);
      return true;
    } catch (e) {
      debugPrint('removeFriend: $e');
      return false;
    }
  }

  Future<Map<String, CompareStats>?> compareWith(int userId) async {
    try {
      final res = await api.get('/social/compare/$userId');
      final data = res.data as Map<String, dynamic>;
      return {
        'me': CompareStats.fromJson(data['me'] as Map<String, dynamic>),
        'friend': CompareStats.fromJson(data['friend'] as Map<String, dynamic>),
      };
    } catch (e) {
      debugPrint('compareWith: $e');
      return null;
    }
  }
}
