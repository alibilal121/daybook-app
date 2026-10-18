part of 'subject_home_screen.dart';

class _FilteredTerm {
  final SchoolTerm term;
  final List<_FilteredUnit> units;
  _FilteredTerm({required this.term, required this.units});
}

class _FilteredUnit {
  final SchoolUnit unit;
  final List<_NumberedLesson> lessons;
  _FilteredUnit({required this.unit, required this.lessons});
}

class _NumberedLesson {
  final SchoolLesson lesson;
  final int number;
  _NumberedLesson({required this.lesson, required this.number});
}

// ── Progress ring painter ──────────────────────────────────────────
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.percent,
    required this.trackColor,
    required this.progressColor,
    required this.stroke,
  });

  final double percent;
  final Color trackColor;
  final Color progressColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, track);

    final value = percent.clamp(0, 100).toDouble();
    if (value > 0) {
      final progress = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = progressColor;
      final sweep = 2 * math.pi * (value / 100);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        progress,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.percent != percent ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor ||
      old.stroke != stroke;
}
