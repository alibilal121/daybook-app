/// Web / unsupported platforms — in-memory only.
/// Keeps the same API so the provider compiles everywhere.
library;

import '../../models/chat.dart';

class ChatLocalDb {
  static Future<ChatLocalDb> open({required int userId}) async {
    if (userId <= 0) throw ArgumentError.value(userId, 'userId');
    return ChatLocalDb._();
  }

  ChatLocalDb._();

  Future<void> close() async {}

  // Conversations
  Future<void> upsertConversation(Conversation c) async {}
  Future<void> upsertConversations(List<Conversation> list) async {}
  Future<List<Conversation>> getConversations() async => [];
  Future<Conversation?> getConversation(int id) async => null;
  Future<void> deleteConversation(int id) async {}

  // Messages
  Future<void> upsertMessage(ChatMessage m) async {}
  Future<void> upsertMessages(List<ChatMessage> list) async {}
  Future<List<ChatMessage>> getMessages(int convId, {int limit = 200}) async =>
      [];
  Future<ChatMessage?> getMessage(int id) async => null;
  Future<void> markMessageDeleted(int id) async {}

  // Pending (offline queue)
  Future<void> queuePending(ChatMessage msg) async {}
  Future<List<ChatMessage>> getPending() async => [];
  Future<void> removePending(String localId) async {}
  Future<void> markPendingFailed(String localId) async {}
  Future<void> bumpPendingRetry(String localId) async {}

  // Sync metadata
  Future<DateTime?> getConversationsSyncedAt() async => null;
  Future<void> setConversationsSyncedAt(DateTime dt) async {}
  Future<DateTime?> getMessagesSyncedAt(int convId) async => null;
  Future<void> setMessagesSyncedAt(int convId, DateTime dt) async {}

  // Maintenance
  Future<void> clearAll() async {}
  Future<int> countMessages(int convId) async => 0;
}
