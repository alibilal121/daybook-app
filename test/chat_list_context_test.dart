import 'dart:convert';
import 'dart:io';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/core/network/connectivity_service.dart';
import 'package:daybook_app/models/chat.dart';
import 'package:daybook_app/providers/chat_provider.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/chat/chat_list_screen.dart';
import 'package:daybook_app/widgets/chat/chat_context_menu.dart';
import 'package:daybook_app/widgets/chat/chat_conversation_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Offline extends ChangeNotifier implements ConnectivityService {
  @override
  bool get isOnline => false;
  @override
  Future<void> checkNow() async {}
}

class _Locale extends LocaleProvider {
  _Locale(super.api, super.prefs, this.code);
  final String code;
  @override
  AppStrings get strings => AppStrings(
      strings: Map<String, String>.from(
          jsonDecode(File('assets/i18n/$code.json').readAsStringSync()) as Map),
      langCode: code,
      isRtl: code == 'ar');
}

class _Chat extends ChatProvider {
  _Chat(super.api, super.prefs, super.connectivity);
  int peeks = 0;
  int archives = 0;
  final conversation = Conversation(
      id: 1,
      type: 'direct',
      title: 'Class friends',
      unreadCount: 4,
      muted: true,
      isFavorite: true,
      isPinned: true,
      lastMessagePreview: 'See you at school',
      lastMessageAt: DateTime(2026, 10, 18, 10, 30));
  @override
  int? get myUserId => 42;
  @override
  List<Conversation> get conversations => [conversation];
  @override
  List<ChatMessage> messagesFor(int id) => [
        ChatMessage(
            id: 7,
            conversationId: 1,
            senderId: 2,
            senderUsername: 'Student',
            body: 'See you at school',
            createdAt: DateTime(2026, 10, 18, 10, 30))
      ];
  @override
  Future<List<ChatMessage>> previewMessages(int id) async {
    peeks++;
    return messagesFor(id);
  }

  @override
  Future<bool> archiveConversation(int id, bool archived) async {
    archives++;
    return true;
  }
}

void main() {
  late _Chat chat;
  late _Offline connectivity;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    connectivity = _Offline();
    chat = _Chat(ApiClient(prefs), prefs, connectivity);
  });
  tearDown(() {
    chat.dispose();
    connectivity.dispose();
  });

  Future<void> pumpList(WidgetTester tester,
      {bool rtl = false, double scale = 1}) async {
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<ChatProvider>.value(value: chat),
          ChangeNotifierProvider<LocaleProvider>(
              create: (_) =>
                  _Locale(ApiClient(prefs), prefs, rtl ? 'ar' : 'en')),
        ],
        child: MaterialApp(
            theme: ThemeData(brightness: Brightness.dark),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: child!)),
            routes: {
              '/chat/thread': (_) =>
                  const Scaffold(body: Text('Opened conversation'))
            },
            home: const Scaffold(body: ChatListScreen()))));
    await tester.pumpAndSettle();
  }

  testWidgets('long press peeks and archive keeps its existing action',
      (tester) async {
    await pumpList(tester);
    await tester.longPress(find.text('Class friends'));
    await tester.pumpAndSettle();
    expect(chat.peeks, 1);
    expect(find.byType(ChatContextPanel), findsOneWidget);
    expect(find.byType(ChatConversationPreview), findsOneWidget);
    await tester.tap(find.text('Archive chat'));
    await tester.pumpAndSettle();
    expect(chat.archives, 1);
    expect(find.byType(ChatContextPanel), findsNothing);
    expect(find.text('Opened conversation'), findsNothing);
  });

  testWidgets('preview header opens the selected conversation', (tester) async {
    await pumpList(tester);
    await tester.longPress(find.text('Class friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(ChatConversationPreview),
        matching: find.text('Class friends')));
    await tester.pumpAndSettle();
    expect(find.text('Opened conversation'), findsOneWidget);
    expect(find.byType(ChatContextPanel), findsNothing);
  });

  testWidgets('small Arabic list and tall menu support large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpList(tester, rtl: true, scale: 1.8);
    expect(tester.takeException(), isNull);
    await tester.longPress(find.text('Class friends'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('حذف المحادثة'));
    expect(tester.takeException(), isNull);
  });
}
