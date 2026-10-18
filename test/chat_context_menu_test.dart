import 'dart:convert';
import 'dart:io';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/models/chat.dart';
import 'package:daybook_app/providers/app_settings_provider.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/widgets/chat/chat_message_menu.dart';
import 'package:daybook_app/widgets/brand/erydu_icons.dart';
import 'package:daybook_app/widgets/chat/chat_conversation_preview.dart';
import 'package:daybook_app/widgets/chat/emoji_picker.dart';
import 'package:daybook_app/widgets/chat/message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  final eventChannels = <String>{};
  const playerChannel = MethodChannel('xyz.luan/audioplayers');
  const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
  const globalEvents = MethodChannel('xyz.luan/audioplayers.global/events');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(globalChannel, (_) async => null);
    messenger.setMockMethodCallHandler(globalEvents, (_) async => null);
    messenger.setMockMethodCallHandler(playerChannel, (call) async {
      if (call.method == 'create') {
        final id = (call.arguments as Map)['playerId'];
        final name = 'xyz.luan/audioplayers/events/$id';
        eventChannels.add(name);
        messenger.setMockMethodCallHandler(
            MethodChannel(name), (_) async => null);
      }
      return null;
    });
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in eventChannels) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
    eventChannels.clear();
    messenger.setMockMethodCallHandler(playerChannel, null);
    messenger.setMockMethodCallHandler(globalChannel, null);
    messenger.setMockMethodCallHandler(globalEvents, null);
  });

  ChatMessage message({String status = 'sent', bool deleted = false}) =>
      ChatMessage(
          id: 7,
          conversationId: 1,
          senderId: 2,
          senderUsername: 'Student',
          body: 'Welcome to the class',
          createdAt: DateTime(2026, 10, 18, 10, 30),
          status: status,
          deleted: deleted);

  Future<void> pumpBubble(WidgetTester tester,
      {required ValueChanged<String> onReact,
      bool rtl = false,
      double scale = 1,
      String status = 'sent',
      bool deleted = false,
      bool showMessage = true,
      VoidCallback? onSelect,
      VoidCallback? onReply,
      ChatMessage? quoted,
      int? replyToId,
      bool group = false,
      Map<String, List<int>> reactions = const {}}) async {
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<LocaleProvider>.value(
              value: _Locale(ApiClient(prefs), prefs, rtl ? 'ar' : 'en')),
          ChangeNotifierProvider(create: (_) => AppSettingsProvider(prefs)),
        ],
        child: MaterialApp(
            theme: ThemeData(brightness: Brightness.dark),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: child!)),
            home: Scaffold(
                body: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
                    child: !showMessage
                        ? const SizedBox.shrink()
                        : MessageBubble(
                            message: ChatMessage(
                              id: 7,
                              conversationId: 1,
                              senderId: 2,
                              senderUsername: 'Student',
                              body: 'Welcome to the class',
                              createdAt: DateTime(2026, 10, 18, 10, 30),
                              status: status,
                              deleted: deleted,
                              reactions: reactions,
                              replyToId: replyToId,
                              replyTo: quoted,
                            ),
                            onSelect: onSelect,
                            isGroupChat: group,
                            currentUserId: 42,
                            onReact: onReact,
                            onReply: onReply ?? () {},
                            onForward: () {},
                            onStar: () {},
                            onPin: () {}))))));
    await tester.pumpAndSettle();
  }

  testWidgets('blur is present on the first overlay frame without fading',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pump();
    final blur = find.byType(BackdropFilter);
    expect(blur, findsOneWidget);
    expect(find.ancestor(of: blur, matching: find.byType(FadeTransition)),
        findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('Reply runs after the focused overlay closes', (tester) async {
    var replied = false;
    await pumpBubble(tester, onReact: (_) {}, onReply: () {
      expect(find.byType(ChatMessageMenu), findsNothing);
      replied = true;
    });
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(replied, true);
  });

  testWidgets('Arabic message menu translates actions and selects this message',
      (tester) async {
    var selected = false;
    await pumpBubble(tester,
        rtl: true, onReact: (_) {}, onSelect: () => selected = true);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    for (final label in ['رد', 'نسخ', 'تمييز', 'تثبيت', 'تحديد رسائل']) {
      expect(find.text(label), findsOneWidget);
    }
    for (final label in ['Copy', 'Star', 'Pin', 'Reply', 'Select messages']) {
      expect(find.text(label), findsNothing);
    }
    await tester.ensureVisible(find.text('تحديد رسائل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحديد رسائل'));
    await tester.pumpAndSettle();
    expect(selected, true);
    expect(find.byType(ChatMessageMenu), findsNothing);
  });

  for (final group in [false, true]) {
    testWidgets(
        'reply quote appears for ${group ? 'group' : 'direct'} messages',
        (tester) async {
      final quote = ChatMessage(
          id: 1,
          conversationId: 1,
          senderId: 3,
          senderUsername: 'Teacher',
          body: 'Original question',
          createdAt: DateTime(2026));
      await pumpBubble(tester,
          onReact: (_) {}, quoted: quote, replyToId: 1, group: group);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Original question'), findsOneWidget);
    });
  }

  testWidgets('unloaded reply still shows a translated quote placeholder',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {}, rtl: true, replyToId: 123);
    expect(find.text('الرسالة الأصلية غير متاحة'), findsOneWidget);
    expect(find.text('رد'), findsOneWidget);
  });

  testWidgets(
      'quick reaction sends its Unicode value and dismisses the overlay',
      (tester) async {
    String? reaction;
    await pumpBubble(tester, onReact: (value) => reaction = value);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsOneWidget);
    expect(find.text('Reply'), findsOneWidget);
    await tester.tap(find.byWidgetPredicate(
        (widget) => widget is EryduEmoji && widget.emoji == '👍'));
    await tester.pumpAndSettle();
    expect(reaction, '👍');
    expect(find.byType(ChatMessageMenu), findsNothing);
  });

  testWidgets('plus opens the existing picker and a choice sends a reaction',
      (tester) async {
    String? reaction;
    await pumpBubble(tester, onReact: (value) => reaction = value);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More emoji'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsNothing);
    expect(find.byType(EmojiPickerSheet), findsOneWidget);
    await tester.tap(find.byWidgetPredicate(
        (widget) => widget is EryduEmoji && widget.emoji == '😀'));
    await tester.pumpAndSettle();
    expect(reaction, '😀');
    expect(find.byType(EmojiPickerSheet), findsNothing);
  });

  testWidgets('message menu preserves the original action order',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    var previous = -1.0;
    for (final label in ['Reply', 'Forward', 'Copy', 'Star', 'Pin']) {
      final top = tester.getTopLeft(find.text(label)).dy;
      expect(top, greaterThan(previous));
      previous = top;
    }
  });

  testWidgets('deleted messages keep the original Reply and Copy entries',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {}, deleted: true);
    await tester.longPress(find.text('Message deleted'));
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    for (final label in ['Forward', 'Star', 'Pin']) {
      expect(find.text(label), findsNothing);
    }
  });

  testWidgets('right click opens the same focused message menu',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    await tester.tap(find.text('Welcome to the class'),
        buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsOneWidget);
  });

  testWidgets('keyboard opens and Escape dismisses the focused menu',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsNothing);
  });

  testWidgets('removing a message closes its menu without an orphan overlay',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    await pumpBubble(tester, onReact: (_) {}, showMessage: false);
    expect(find.byType(ChatMessageMenu), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reaction badges toggle the existing reaction value',
      (tester) async {
    String? chosen;
    await pumpBubble(tester,
        onReact: (emoji) => chosen = emoji,
        reactions: const {
          '👍': [42, 7]
        });
    await tester.tap(find.text('👍'));
    await tester.pumpAndSettle();
    expect(chosen, '👍');
    expect(find.byType(ChatMessageMenu), findsNothing);
  });

  testWidgets('the focused copy retains the original bubble size and position',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {});
    final bubble = find.byWidgetPredicate(
        (widget) => widget is Container && widget.key is GlobalKey);
    final original = tester.getRect(bubble);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    final focused = tester.getRect(find.byKey(ChatMessageMenu.messageKey));
    expect(focused, original);
    expect(
        find.descendant(
            of: find.byKey(ChatMessageMenu.messageKey),
            matching: find.text('Welcome to the class')),
        findsOneWidget);
  });

  testWidgets('outside tap dismisses without reacting', (tester) async {
    final reactions = <String>[];
    await pumpBubble(tester, onReact: reactions.add);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(790, 590));
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsNothing);
    expect(reactions, isEmpty);
  });

  testWidgets(
      'short RTL viewport with large text keeps menu actions scrollable',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpBubble(tester, onReact: (_) {}, rtl: true, scale: 1.8);
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final pin = find.text('تثبيت');
    await tester.ensureVisible(pin);
    expect(pin, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('message menu retains its original options on pending messages',
      (tester) async {
    await pumpBubble(tester, onReact: (_) {}, status: 'pending');
    await tester.longPress(find.text('Welcome to the class'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatMessageMenu), findsOneWidget);
    for (final label in ['Reply', 'Forward', 'Copy', 'Star', 'Pin']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets(
      'conversation preview shows recent messages and opens only on header tap',
      (tester) async {
    var opens = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 340,
                height: 230,
                child: ChatConversationPreview(
                    name: 'Class',
                    fallback: 'No messages',
                    initialMessages: [message()],
                    messages: Future.value([message()]),
                    onOpen: () => opens++)))));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to the class'), findsOneWidget);
    await tester.tap(find.text('Welcome to the class'));
    expect(opens, 0);
    await tester.tap(find.text('Class'));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });
}
