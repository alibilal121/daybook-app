import 'package:daybook_app/widgets/chat/chat_message_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> showMenu(
  WidgetTester tester, {
  Rect anchor = const Rect.fromLTWH(150, 300, 200, 60),
  Size screen = const Size(400, 800),
  bool alignRight = true,
  bool rtl = false,
  double scale = 1,
  double keyboard = 0,
}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(
        data: MediaQueryData(
            size: screen,
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard)),
        child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: child!)),
    home: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ChatMessageMenu(
          anchor: anchor,
          alignRight: alignRight,
          animation: const AlwaysStoppedAnimation(1),
          message: Container(
              width: anchor.width, height: anchor.height, color: Colors.green),
          reactions: const SizedBox(height: 54),
          actions: const SizedBox(width: 280, height: 180),
          onDismiss: () {},
        )),
  ));
}

void main() {
  testWidgets(
      'actual message stays anchored with reactions above and actions below',
      (tester) async {
    const anchor = Rect.fromLTWH(150, 300, 200, 60);
    await showMenu(tester, anchor: anchor);
    final message = tester.getRect(find.byKey(ChatMessageMenu.messageKey));
    final reactions = tester.getRect(find.byKey(ChatMessageMenu.reactionsKey));
    final actions = tester.getRect(find.byKey(ChatMessageMenu.actionsKey));
    expect(message, anchor);
    expect(reactions.bottom, message.top - 8);
    expect(actions.top, message.bottom + 8);
    expect(reactions.right, anchor.right);
    expect(actions.right, anchor.right);
    expect(tester.takeException(), isNull);
  });

  testWidgets('top and bottom messages keep the complete menu in the viewport',
      (tester) async {
    for (final y in [4.0, 740.0]) {
      await showMenu(tester, anchor: Rect.fromLTWH(180, y, 200, 60));
      final bar = tester.getRect(find.byKey(ChatMessageMenu.reactionsKey));
      final message = tester.getRect(find.byKey(ChatMessageMenu.messageKey));
      final actions = tester.getRect(find.byKey(ChatMessageMenu.actionsKey));
      expect(bar.top, greaterThanOrEqualTo(12));
      expect(actions.bottom, lessThanOrEqualTo(788));
      expect(bar.bottom, lessThan(message.top));
      expect(message.bottom, lessThan(actions.top));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('physical sent and received alignment remains correct in Arabic',
      (tester) async {
    await showMenu(tester,
        rtl: true,
        alignRight: false,
        anchor: const Rect.fromLTWH(20, 300, 200, 60));
    expect(tester.getRect(find.byKey(ChatMessageMenu.actionsKey)).left, 20);
    await showMenu(tester, rtl: true, alignRight: true);
    expect(tester.getRect(find.byKey(ChatMessageMenu.actionsKey)).right, 350);
  });

  testWidgets(
      'keyboard and tall messages leave reactions and actions accessible',
      (tester) async {
    await showMenu(tester,
        keyboard: 280, anchor: const Rect.fromLTWH(100, 300, 250, 1800));
    final message = tester.getRect(find.byKey(ChatMessageMenu.messageKey));
    final actions = tester.getRect(find.byKey(ChatMessageMenu.actionsKey));
    expect(message.height, lessThan(1800));
    expect(actions.bottom, lessThanOrEqualTo(508));
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text falls back to a bottom sheet', (tester) async {
    await showMenu(tester, scale: 2);
    expect(find.byKey(ChatMessageMenu.messageKey), findsNothing);
    expect(find.byKey(ChatMessageMenu.reactionsKey), findsOneWidget);
    expect(find.byKey(ChatMessageMenu.actionsKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short landscape viewport uses the same accessible fallback',
      (tester) async {
    await showMenu(tester, screen: const Size(700, 320));
    expect(find.byKey(ChatMessageMenu.messageKey), findsNothing);
    expect(find.byKey(ChatMessageMenu.actionsKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
