import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'materials.dart';
import 'broomrider/br_painter.dart';
import 'broomrider/br_variants.dart';
import 'math_utils.dart';

/// Ported from `src/pages/adventure/ChooseStage.jsx`.
///
/// The rider waits at the centre; every enrolled school book orbits as
/// a small crystal in its own accent color. Picking one is the promise
/// to "focus on that book first". The chosen id is returned via
/// `onComplete(bookId)`; the caller persists it and enters the world.
class ChooseStageScreen extends StatefulWidget {
  const ChooseStageScreen({
    super.key,
    this.baseCode = 'boy',
    required this.locations,
    this.onComplete,
    this.onCancel,
  });

  final String baseCode;
  final List<ChooseBook> locations;
  final void Function(String bookId)? onComplete;
  final VoidCallback? onCancel;

  @override
  State<ChooseStageScreen> createState() => _ChooseStageScreenState();
}

class ChooseBook {
  final String id;
  final String? titleEn;
  final String? titleAr;
  final String? subjectCode;
  final Color accent;
  final double bob;
  const ChooseBook({
    required this.id,
    this.titleEn,
    this.titleAr,
    this.subjectCode,
    required this.accent,
    this.bob = 0,
  });
}

class _ChooseStageScreenState extends State<ChooseStageScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _t = 0;

  String? _pickedId;
  String? _hoveredId;
  bool _confirmed = false;
  double _flyProgress = 0;
  Offset? _flyFrom;

  // Cached hit regions — {x, y, r} per crystal, updated each frame.
  final List<_Hit> _hits = [];

  // Star field — deterministic from a seed.
  late final List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    _stars = _buildStars();
    _ticker = createTicker(_onTick)..start();
  }

  List<_Star> _buildStars() {
    final rng = Mulberry32(0xABCD);
    return List.generate(90, (i) {
      return _Star(
        x: rng.next(),
        y: rng.next(),
        phase: i * 2.7,
      );
    });
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0 || dt > 0.1) return;
    _t += dt;
    if (_pickedId != null && _flyProgress < 1) {
      _flyProgress = math.min(1.0, _flyProgress + dt / 0.78);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTapUp(TapUpDetails d, Size size) {
    if (_pickedId != null) return;
    final p = d.localPosition;
    for (final h in _hits) {
      if ((p - Offset(h.x, h.y)).distance < h.r) {
        setState(() {
          _pickedId = h.id;
          _flyFrom = Offset(h.x, h.y);
          _flyProgress = 0;
        });
        return;
      }
    }
  }

  void _onHover(PointerHoverEvent e) {
    String? h;
    for (final hit in _hits) {
      if ((e.localPosition - Offset(hit.x, hit.y)).distance < hit.r) {
        h = hit.id;
        break;
      }
    }
    if (h != _hoveredId) setState(() => _hoveredId = h);
  }

  void _enter() {
    if (_pickedId == null || _confirmed) return;
    final id = _pickedId!;
    setState(() => _confirmed = true);
    storeMaterial(id);
    widget.onComplete?.call(id);
    // Also pop with the picked id so callers using pushNamed().then(...)
    // get the result. Without this the screen fades to invisible but
    // stays mounted, blocking the world underneath — the "black screen".
    Future.delayed(const Duration(milliseconds: 380), () {
      if (mounted) Navigator.of(context).pop(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    final displayId = _pickedId ?? _hoveredId;
    final displayBook = displayId == null
        ? null
        : widget.locations.firstWhere(
            (b) => b.id == displayId,
            orElse: () => widget.locations.first,
          );

    return AnimatedOpacity(
      opacity: _confirmed ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 550),
      child: Scaffold(
        backgroundColor: const Color(0xFF05060F),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return Listener(
              onPointerHover: _onHover,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _onTapUp(d, size),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _ChooseStagePainter(
                          books: widget.locations,
                          t: _t,
                          pickedId: _pickedId,
                          hoveredId: _hoveredId,
                          flyProgress: _flyProgress,
                          flyFrom: _flyFrom,
                          stars: _stars,
                          baseCode: widget.baseCode,
                          onHits: (hits) {
                            _hits
                              ..clear()
                              ..addAll(hits);
                          },
                        ),
                      ),
                    ),

                    // Cancel button
                    if (widget.onCancel != null && !_confirmed)
                      Positioned(
                        top: 24,
                        left: isAr ? 24 : null,
                        right: isAr ? null : 24,
                        child: _RoundIconBtn(
                          onTap: widget.onCancel!,
                          child: const Text('×', style: TextStyle(fontSize: 22)),
                        ),
                      ),

                    // Title + dynamic subtitle
                    Positioned(
                      top: 48,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Column(
                          children: [
                            Text(
                              isAr ? 'اختر جوهرتك' : 'Choose Your Focus',
                              style: TextStyle(
                                fontSize: 46,
                                fontWeight: FontWeight.w600,
                                letterSpacing: isAr ? 1 : 3,
                                color: const Color(0xFFF7E3B0),
                                shadows: const [
                                  Shadow(
                                    color: Color(0x66E8C87A),
                                    blurRadius: 40,
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 20,
                              child: Text(
                                displayBook == null
                                    ? 'A gem orbits the rider. Choose one.'
                                    : _pickedId != null
                                        ? '${displayBook.titleEn ?? ''} · ${displayBook.titleAr ?? ''}'
                                        : '${displayBook.titleEn ?? ''} ${displayBook.titleAr ?? ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  letterSpacing: 2,
                                  color: Color(0x6BE8C87A),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Enter button
                    Positioned(
                      bottom: 56,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _EnterButton(
                          enabled: _pickedId != null,
                          label: _pickedId != null
                              ? (isAr ? 'ادخل الأطلس' : 'Enter the Atlas')
                              : (isAr ? 'اختر جوهرة' : 'Pick a gem'),
                          onTap: _enter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Star {
  final double x, y, phase;
  const _Star({required this.x, required this.y, required this.phase});
}

class _Hit {
  final String id;
  final double x, y, r;
  const _Hit({required this.id, required this.x, required this.y, required this.r});
}

// ═══════════════════════════════════════════════════════════════════
//  Painter
// ═══════════════════════════════════════════════════════════════════
class _ChooseStagePainter extends CustomPainter {
  _ChooseStagePainter({
    required this.books,
    required this.t,
    required this.pickedId,
    required this.hoveredId,
    required this.flyProgress,
    required this.flyFrom,
    required this.stars,
    required this.baseCode,
    required this.onHits,
  });

  final List<ChooseBook> books;
  final double t;
  final String? pickedId;
  final String? hoveredId;
  final double flyProgress;
  final Offset? flyFrom;
  final List<_Star> stars;
  final String baseCode;
  final void Function(List<_Hit>) onHits;

  @override
  void paint(Canvas canvas, Size size) {
    final entrySaveCount = canvas.getSaveCount();
    try {
      _paint(canvas, size);
    } finally {
      // Force the canvas back to how we found it. If any helper
      // leaves a save() open, this cleans it silently.
      canvas.restoreToCount(entrySaveCount);
    }
  }

  void _paint(Canvas canvas, Size size) {
    final W = size.width;
    final H = size.height;
    final cx = W / 2;
    final cy = H * 0.52;

    // ── Backdrop ───────────────────────────────────────────────
    final bgRect = Rect.fromLTWH(0, 0, W, H);
    final bg = RadialGradient(
      center: Alignment(cx / W * 2 - 1, cy * 0.9 / H * 2 - 1),
      radius: math.max(W, H) * 0.9 / math.max(W, H),
      colors: const [
        Color(0xFF2C1442),
        Color(0xFF0C0B22),
        Color(0xFF05060F),
      ],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(bgRect);
    canvas.drawRect(bgRect, Paint()..shader = bg);

    // ── Stars ──────────────────────────────────────────────────
    for (final s in stars) {
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 1.6 + s.phase));
      canvas.drawRect(
        Rect.fromLTWH(s.x * W, s.y * H, 1, 1),
        Paint()..color = const Color(0xFFFFF6E0).withValues(alpha: 0.5 * tw),
      );
    }

    // ── Orbit ring ─────────────────────────────────────────────
    final count = math.max(books.length, 1);
    final rx = (0.30 + math.min(count, 10) * 0.018) * math.min(W, H);
    final ry = rx * 0.42;

    canvas.save();
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      Paint()
        ..color = const Color(0x24E8C87A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..blendMode = BlendMode.screen,
    );
    canvas.restore();

    // ── Centre dais ────────────────────────────────────────────
    canvas.save();
    final daisRect = Rect.fromCircle(center: Offset(cx, cy + 60), radius: 160);
    final dais = RadialGradient(
      colors: const [
        Color(0x38E8C87A),
        Color(0x00E8C87A),
      ],
    ).createShader(daisRect);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 60), width: 320, height: 80),
      Paint()..shader = dais..blendMode = BlendMode.screen,
    );
    canvas.restore();

    // ── Orbiting books + collect hits ──────────────────────────
    final hits = <_Hit>[];
    for (var idx = 0; idx < books.length; idx++) {
      final book = books[idx];
      final ang = t * 0.30 + (idx / count) * math.pi * 2;
      final mx = cx + math.cos(ang) * rx;
      final my = cy + math.sin(ang) * ry;

      var x = mx, y = my, sc = 2.0, rot = 0.0;
      if (pickedId == book.id) {
        final p = flyProgress.clamp(0.0, 1.0);
        final e = 1 - math.pow(1 - p, 3).toDouble();
        final tx = cx + 40;
        final ty = cy - 8;
        final fx = flyFrom?.dx ?? mx;
        final fy = flyFrom?.dy ?? my;
        x = fx + (tx - fx) * e;
        y = fy + (ty - fy) * e - math.sin(p * math.pi) * 60;
        sc = 2.0 + e * 0.6;
        rot = e * 3.5;
      }

      final hot = hoveredId == book.id ? 1.0 : 0.0;

      canvas.save();
      canvas.translate(x, y);
      drawBookCrystal(
        canvas, 0, 0, sc, book.accent, t,
        hot: hot,
        rotate: rot,
        subjectCode: book.subjectCode ?? '',
        bob: book.bob,
      );
      canvas.restore();

      hits.add(_Hit(id: book.id, x: x, y: y, r: 42 * sc));
    }
    onHits(hits);

    // ── Rider at centre ────────────────────────────────────────
    canvas.save();
    canvas.translate(cx, cy + 60);
    final s = math.min(W, H) / 200 * 1.15;
    canvas.scale(s, s);

    // Aura behind rider
    final auraRect = Rect.fromCircle(center: const Offset(0, -30), radius: 80);
    final aura = RadialGradient(
      colors: const [
        Color(0x4DE8C87A),
        Color(0x1AE8C87A),
        Color(0x00E8C87A),
      ],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(auraRect);
    canvas.drawCircle(const Offset(0, -30), 80, Paint()..shader = aura);

    // Trail behind rider
    final trail = <Offset>[];
    for (var i = 0; i < 8; i++) {
      trail.add(Offset(
        -16.0 - i * 2,
        4 + math.sin(t + i * 0.4) * 2,
      ));
    }

    drawBroomrider(
      canvas,
      0,
      0,
      t,
      0,
      0.08,
      variant: resolveVariant(code: baseCode),
      trail: trail,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChooseStagePainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════
//  UI pieces
// ═══════════════════════════════════════════════════════════════════
class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.06),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0x6BE8C87A)),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFFF7E3B0),
              fontFamily: 'serif',
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _EnterButton extends StatelessWidget {
  const _EnterButton({
    required this.enabled,
    required this.label,
    required this.onTap,
  });
  final bool enabled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      transform: Matrix4.translationValues(0, enabled ? -2 : 0, 0),
      decoration: BoxDecoration(
        gradient: enabled
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF7E3B0), Color(0xFFC4765A)],
              )
            : null,
        color: enabled ? null : const Color(0x0FE8C87A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: enabled
              ? const Color(0x80FFF0D2)
              : const Color(0x2EE8C87A),
        ),
        boxShadow: enabled
            ? [
                const BoxShadow(
                  color: Color(0x73E8C87A),
                  blurRadius: 32,
                  offset: Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 46, vertical: 16),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 13,
                letterSpacing: 2.6,
                fontWeight: FontWeight.w700,
                color: enabled
                    ? const Color(0xFF0A0818)
                    : const Color(0x6BE8C87A),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
