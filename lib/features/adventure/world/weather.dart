import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Ported from `engine/weather.js`. One of three moods picked per load.
enum WeatherKind { clear, mist, rain }

/// Weighted pick — 85% clear, 10% mist, 5% rain.
WeatherKind pickWeather([math.Random? rng]) {
  final r = (rng ?? math.Random()).nextDouble();
  if (r < 0.85) return WeatherKind.clear;
  if (r < 0.95) return WeatherKind.mist;
  return WeatherKind.rain;
}

class _RainDrop {
  final double x, y, vy, vx, len, alpha, thick;
  const _RainDrop({
    required this.x,
    required this.y,
    required this.vy,
    required this.vx,
    required this.len,
    required this.alpha,
    required this.thick,
  });
}

List<_RainDrop>? _rainCache;

List<_RainDrop> _initRain() {
  if (_rainCache != null) return _rainCache!;
  final rng = math.Random(0x517A1F);
  _rainCache = List.generate(70, (_) {
    return _RainDrop(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      vy: 700 + rng.nextDouble() * 400,
      vx: -70 - rng.nextDouble() * 40,
      len: 10 + rng.nextDouble() * 14,
      alpha: 0.35 + rng.nextDouble() * 0.35,
      thick: 0.8 + rng.nextDouble() * 0.6,
    );
  });
  return _rainCache!;
}

void drawWeather(Canvas ctx, double w, double h, double t, WeatherKind kind) {
  if (w <= 0 || h <= 0) return;
  switch (kind) {
    case WeatherKind.clear:
      return;
    case WeatherKind.mist:
      _drawMist(ctx, w, h, t);
      return;
    case WeatherKind.rain:
      _drawRain(ctx, w, h, t);
      return;
  }
}

void _drawMist(Canvas ctx, double w, double h, double t) {
  if (w <= 0 || h <= 0) return;
  ctx.save();

  final bands = [
    _MistBand(y: h * 0.36, height: h * 0.20, speed: 6.0, alpha: 0.14),
    _MistBand(y: h * 0.58, height: h * 0.24, speed: -9.0, alpha: 0.10),
  ];

  for (final b in bands) {
    final off = (t * b.speed) % (w * 1.6);
    final grad = ui.Gradient.linear(
      Offset(0, b.y - b.height / 2),
      Offset(0, b.y + b.height / 2),
      [
        const Color(0x00FFECC8),
        Color.fromRGBO(255, 236, 200, b.alpha),
        const Color(0x00FFECC8),
      ],
      const [0.0, 0.5, 1.0],
    );
    ctx.drawRect(
      Rect.fromLTWH(-off - w * 0.3, b.y - b.height / 2, w * 1.6, b.height),
      Paint()..shader = grad,
    );
  }

  // Warm tint
  ctx.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()..color = const Color(0x0DF8E2BE),
  );
  ctx.restore();
}

class _MistBand {
  final double y, height, speed, alpha;
  const _MistBand({
    required this.y,
    required this.height,
    required this.speed,
    required this.alpha,
  });
}

void _drawRain(Canvas ctx, double w, double h, double t) {
  if (w <= 0 || h <= 0) return;
  final drops = _initRain();

  ctx.save();
  // Cool tint
  ctx.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()..color = const Color(0x0F788CAA),
  );

  for (final r in drops) {
    final y = (r.y * h + t * r.vy) % (h + 60) - 30;
    final x = (r.x * w + t * r.vx) % (w + 60) - 30;
    final dx = r.vx / r.vy.abs() * r.len;
    final dy = r.len;

    ctx.drawLine(
      Offset(x, y),
      Offset(x + dx, y + dy),
      Paint()
        ..color = const Color(0xFFC8DCF0).withValues(alpha: r.alpha)
        ..strokeWidth = r.thick
        ..strokeCap = StrokeCap.round,
    );
  }
  ctx.restore();
}
