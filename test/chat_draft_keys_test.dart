import 'package:daybook_app/core/chat/chat_draft_keys.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('drafts for the same conversation belong to distinct accounts', () {
    final first = ChatDraftKeys.forConversation(userId: 42, conversationId: 7);
    final second = ChatDraftKeys.forConversation(userId: 43, conversationId: 7);
    expect(first, isNot(second));
    expect(ChatDraftKeys.conversationForUser(first, 42), 7);
    expect(ChatDraftKeys.conversationForUser(first, 43), isNull);
    expect(ChatDraftKeys.conversationForUser(second, 42), isNull);
    expect(ChatDraftKeys.conversationForUser(second, 43), 7);
  });

  test('unowned historic drafts are never assigned to newer logins', () {
    expect(ChatDraftKeys.conversationForUser('chat_draft_7', 42), isNull);
    expect(ChatDraftKeys.conversationForUser('chat_draft_7', 43), isNull);
    expect(
        ChatDraftKeys.conversationForUser(
            'chat_draft_user_42_conversation_7', 4),
        isNull);
  });

  test('invalid identity and malformed keys are rejected', () {
    expect(
      () => ChatDraftKeys.forConversation(userId: 0, conversationId: 7),
      throwsArgumentError,
    );
    expect(
      () => ChatDraftKeys.forConversation(userId: 42, conversationId: -1),
      throwsArgumentError,
    );
    expect(
        ChatDraftKeys.conversationForUser(
            'chat_draft_user_42_conversation_xyz', 42),
        isNull);
    expect(
        ChatDraftKeys.conversationForUser(
            'chat_draft_user_42_conversation_0', 42),
        isNull);
  });
}
