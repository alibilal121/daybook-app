/// Account-specific keys for unsent chat drafts.
///
/// Historic `chat_draft_<conversationId>` keys are preserved but never
/// automatically assigned to whoever signs in next; their owner is unknown.
abstract final class ChatDraftKeys {
  static String forConversation({
    required int userId,
    required int conversationId,
  }) {
    if (userId <= 0 || conversationId <= 0) {
      throw ArgumentError('Positive user and conversation IDs required');
    }
    return 'chat_draft_user_${userId}_conversation_$conversationId';
  }

  static int? conversationForUser(String key, int userId) {
    if (userId <= 0) return null;
    final prefix = 'chat_draft_user_${userId}_conversation_';
    if (!key.startsWith(prefix)) return null;
    final id = int.tryParse(key.substring(prefix.length));
    return id != null && id > 0 ? id : null;
  }
}
