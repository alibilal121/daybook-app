import 'dart:io';
import 'dart:ui' as ui;
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/lesson/erydu_feedback_owl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exports the actual Flutter owl and its two reactions for React', (tester) async {
    await tester.binding.setSurfaceSize(const Size(256, 256));
    final target = Directory('tool/feedback-owl-export')..createSync(recursive: true);
    final key = GlobalKey();
    Widget stage(bool? state) => MaterialApp(home: Center(child: RepaintBoundary(
      key: key,
      child: EryduFeedbackOwl(isCorrect: state, size: 256,
        correctColor: DbColors.light.success, incorrectColor: DbColors.light.danger),
    )));
    await tester.pumpWidget(stage(null));
    await tester.pump();
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final idle = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
    final idleBytes = await tester.runAsync(() => idle!.toByteData(format: ui.ImageByteFormat.png));
    File('${target.path}/owl-idle.png').writeAsBytesSync(idleBytes!.buffer.asUint8List());
    idle!.dispose();
    for (final state in [true, false]) {
      await tester.pumpWidget(stage(null)); await tester.pump();
      await tester.pumpWidget(stage(state)); await tester.pump();
      final recorder = ui.PictureRecorder(); final canvas = Canvas(recorder);
      for (var frame = 0; frame < 19; frame++) {
        if (frame > 0) await tester.pump(const Duration(milliseconds: 50));
        final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
        canvas.drawImage(image!, Offset(frame * 256.0, 0), Paint());
        if (frame == 18) {
          final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
          File('${target.path}/owl-${state ? 'correct' : 'wrong'}-still.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        }
        image.dispose();
      }
      final picture = recorder.endRecording();
      final sheet = await tester.runAsync(() => picture.toImage(19 * 256, 256));
      final bytes = await tester.runAsync(() => sheet!.toByteData(format: ui.ImageByteFormat.png));
      File('${target.path}/owl-${state ? 'correct' : 'wrong'}-frames.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      sheet!.dispose(); picture.dispose();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.binding.setSurfaceSize(null);
  });
}
