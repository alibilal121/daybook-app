import 'dart:math' as math;
import 'dart:ui';

import 'math_utils.dart';

/// A single gate on a book's journey road. Populated by the screen after
/// merging the `/adventure/world-tree` payload by subject_id.
class WorldGate {
  final String lessonId;
  final int index; // 1-based display index
  final String titleEn;
  final String titleAr;
  final bool passed;
  final bool unlocked;
  final Map<String, dynamic>? blockedBy;

  const WorldGate({
    required this.lessonId,
    required this.index,
    required this.titleEn,
    required this.titleAr,
    required this.passed,
    required this.unlocked,
    this.blockedBy,
  });
}

/// Ported from `engine/world.js`. Shapes match the JS structures exactly
/// so the painter can walk them identically.
class WorldBook {
  final String id;
  final int index;
  final double x;
  final double y;
  final double bob;
  final bool locked;
  final bool current;
  final Color accent;
  final String? title;
  final String? code;

  /// Gates are attached after the world is built; empty until then.
  List<WorldGate> gates;

  /// Current gate lesson id — set together with [gates].
  String? currentGateId;

  /// Per-frame proximity state (0..1). Mutated by the screen's tick.
  double hot;
  double glow;

  WorldBook({
    required this.id,
    required this.index,
    required this.x,
    required this.y,
    required this.bob,
    required this.locked,
    required this.current,
    required this.accent,
    this.title,
    this.code,
    List<WorldGate>? gates,
    this.currentGateId,
    this.hot = 0,
    this.glow = 0,
  }) : gates = gates ?? <WorldGate>[];
}

class CloudLobe {
  final double dx, dy, r;
  const CloudLobe(this.dx, this.dy, this.r);
}

class Cloud {
  final double depth, x, y, r, speed, alpha;
  final bool warm;
  final List<CloudLobe> lobes;
  const Cloud({
    required this.depth,
    required this.x,
    required this.y,
    required this.r,
    required this.speed,
    required this.alpha,
    required this.warm,
    required this.lobes,
  });
}

class Bird {
  final double dx, dy, phase, speed, scale;
  const Bird(this.dx, this.dy, this.phase, this.speed, this.scale);
}

class Flock {
  final double depth, x, y, speed;
  final List<Bird> birds;
  const Flock({
    required this.depth,
    required this.x,
    required this.y,
    required this.speed,
    required this.birds,
  });
}

class WorldData {
  final double width;
  final List<WorldBook> books;
  final List<Cloud> clouds;
  final List<Flock> flocks;
  const WorldData({
    required this.width,
    required this.books,
    required this.clouds,
    required this.flocks,
  });
}

/// Minimal location input the world builder needs.
class LocInput {
  final String id;
  final String? code;
  final String? title;
  final String? accent;
  final bool locked;
  final bool current;
  const LocInput({
    required this.id,
    this.code,
    this.title,
    this.accent,
    this.locked = false,
    this.current = false,
  });
}

WorldData buildWorld(List<LocInput> locations) {
  final width = math.max(
    AdventureWorldWidth.min,
    AdventureWorldWidth.spacing * locations.length + AdventureWorldWidth.pad,
  );

  final books = <WorldBook>[];
  for (var i = 0; i < locations.length; i++) {
    final loc = locations[i];
    final p = bookPosition(i);
    books.add(WorldBook(
      id: loc.id,
      index: i,
      x: p.x,
      y: p.y,
      bob: bookBob(i),
      locked: loc.locked,
      current: loc.current,
      accent: hexToColor(loc.accent),
      title: loc.title,
      code: loc.code,
    ));
  }

  final rng = Mulberry32(0xC0FFEE);
  return WorldData(
    width: width,
    books: books,
    clouds: _buildClouds(rng),
    flocks: _buildFlocks(rng),
  );
}

class AdventureWorldWidth {
  static const double min = 2400;
  static const double spacing = 780;
  static const double pad = 1200;
}

List<Cloud> _buildClouds(Mulberry32 rng) {
  const count = 18;
  final clouds = <Cloud>[];
  for (var i = 0; i < count; i++) {
    final depth = rng.next();
    final r = 20 + depth * 34;
    final lobes = <CloudLobe>[];

    final baseN = 3 + (rng.next() * 3).floor();
    var cursor = -(baseN - 1) * r * 0.42;
    for (var k = 0; k < baseN; k++) {
      final edge = (k - (baseN - 1) / 2).abs() / math.max(1, (baseN - 1) / 2);
      lobes.add(CloudLobe(
        cursor,
        rng.next() * r * 0.10,
        r * (1.02 - edge * 0.34) * (0.9 + rng.next() * 0.2),
      ));
      cursor += r * (0.62 + rng.next() * 0.26);
    }
    final topN = 2 + (rng.next() * 2).floor();
    for (var k = 0; k < topN; k++) {
      lobes.add(CloudLobe(
        (rng.next() - 0.5) * r * 1.7,
        -r * (0.40 + rng.next() * 0.44),
        r * (0.48 + rng.next() * 0.32),
      ));
    }

    clouds.add(Cloud(
      depth: depth,
      x: rng.next() * 3000,
      y: depth * 900,
      r: r * 1.7,
      speed: 0.05 + depth * 0.26,
      alpha: 0.26 + depth * 0.46,
      warm: rng.next() >= 0.5,
      lobes: lobes,
    ));
  }
  clouds.sort((a, b) => a.depth.compareTo(b.depth));
  return clouds;
}

List<Flock> _buildFlocks(Mulberry32 rng) {
  const count = 6;
  final flocks = <Flock>[];
  for (var i = 0; i < count; i++) {
    final depth = rng.next();
    final n = 4 + (rng.next() * 7).floor();
    final spread = 16 + rng.next() * 12;
    final birds = <Bird>[];
    for (var k = 0; k < n; k++) {
      final rank = (k / 2).ceil();
      final side = k == 0 ? 0 : (k % 2 == 1 ? -1 : 1);
      birds.add(Bird(
        -rank * spread * (1.0 + rng.next() * 0.3),
        side * rank * spread * 0.52 + (rng.next() - 0.5) * 6,
        rng.next() * math.pi * 2,
        7 + rng.next() * 5,
        (0.5 + depth * 0.8) * (0.88 + rng.next() * 0.24),
      ));
    }
    flocks.add(Flock(
      depth: depth,
      x: rng.next() * 2200,
      y: depth * 900,
      speed: 14 + depth * 44,
      birds: birds,
    ));
  }
  flocks.sort((a, b) => a.depth.compareTo(b.depth));
  return flocks;
}
