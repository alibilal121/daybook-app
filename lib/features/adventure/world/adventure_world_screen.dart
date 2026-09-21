import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import 'constants.dart';
import 'math_utils.dart';
import 'world_model.dart';
import 'world_painter.dart';
import 'weather.dart';
import '../../../core/api/api_client.dart';
import 'world_api.dart';
import 'broomrider/br_variants.dart';
import 'materials.dart';
import 'choose_stage_screen.dart';
import 'adventure_audio.dart';
import '../widgets/sound_picker_sheet.dart';

/// Native replacement for the WebView Adventure World.
/// Loads world data from the same API endpoints, ticks a render loop,
/// draws via `WorldPainter`. Scaffold version: books + placeholder rider
/// + joystick. Fog-of-war, sounds, ornate UI, and the full broomrider
/// animation are ported in subsequent commits.
class AdventureWorldScreen extends StatefulWidget {
  const AdventureWorldScreen({super.key});

  @override
  State<AdventureWorldScreen> createState() => _AdventureWorldScreenState();
}

class _AdventureWorldScreenState extends State<AdventureWorldScreen>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _time = 0;

  // World state
  WorldData? _world;
  WeatherKind _weather = WeatherKind.clear;
  late final AdventureWorldApi _api;
  bool _loaded = false;
  String? _loadError;
  RiderVariant _rider = seeker;
  int _hearts = 0;
  int _heartsMax = 5;
  bool _muted = false;
  AdventurePalette _palette = AdventurePalette.light;

  // Player state — matches the JS `player` object in AdventureWorld.jsx.
  double _px = 500, _py = 0;
  double _vx = 0, _vy = 0;

  // Camera — lerps toward player.
  Offset _cam = const Offset(500, 0);

  // Input — joystick state mirrors the web's joyActive/joyOrigin/joyVec.
  bool _joyActive = false;
  Offset _joyOrigin = Offset.zero;
  Offset _joyVec = Offset.zero;
  static const double _joyMaxRadius = 60;

  // Near book detection
  String? _nearBookId;

  @override
  void initState() {
    super.initState();
    // Go edge-to-edge: hides status bar for a fullscreen game feel.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _api = AdventureWorldApi(context.read<ApiClient>());
    _loadWorld();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _changeBook() async {
    try {
      final locs = await _api.locations();
      final books = locs.map((r) => ChooseBook(
        id: r['id'].toString(),
        titleEn: r['title_en']?.toString(),
        titleAr: r['title_ar']?.toString(),
        subjectCode: r['subject_code']?.toString(),
        accent: _parseHexColor(r['accent_color']?.toString()) ??
            const Color(0xFFE8C87A),
        bob: (r['rank_order'] as num?)?.toDouble() ?? 0,
      )).toList();
      if (!mounted) return;
      final picked = await Navigator.of(context).pushNamed(
        '/adventure/choose',
        arguments: {'baseCode': 'boy', 'locations': books},
      );
      if (picked is String && picked.isNotEmpty) {
        await storeMaterial(picked);
        if (!mounted) return;
        setState(() => _loaded = false);
        await _loadWorld();
      }
    } catch (e) {
      debugPrint('[changeBook] $e');
    }
  }

  Future<void> _loadWorld() async {
    try {
      // ── 1. If no book is stored, show the chooser first ──
      final stored = await readStoredMaterial();
      if (stored == null && mounted) {
        final locs = await _api.locations();
        final books = locs.map((r) => ChooseBook(
          id: r['id'].toString(),
          titleEn: r['title_en']?.toString(),
          titleAr: r['title_ar']?.toString(),
          subjectCode: r['subject_code']?.toString(),
          accent: _parseHexColor(r['accent_color']?.toString()) ??
              const Color(0xFFE8C87A),
          bob: (r['rank_order'] as num?)?.toDouble() ?? 0,
        )).toList();

        if (books.isEmpty) {
          throw StateError('No adventure books to choose from');
        }

        if (!mounted) return;
        final picked = await Navigator.of(context).pushNamed(
          '/adventure/choose',
          arguments: {
            'baseCode': 'boy',
            'locations': books,
          },
        );

        if (picked is String && picked.isNotEmpty) {
          await storeMaterial(picked);
          // continue — fall through to normal load with stored pick set
        } else {
          // User cancelled — pop the world screen
          if (mounted) Navigator.of(context).pop();
          return;
        }
      }

      // ── 2. Normal load ──
      final results = await Future.wait<dynamic>([
        _api.locations(),
        _api.progress(),
        _api.me(),
      ]);

      final locationsRaw = results[0] as List<Map<String, dynamic>>;
      final progress = results[1] as Map<String, dynamic>;
      final me = results[2] as Map<String, dynamic>?;

      final unlocked = Set<String>.from(
        (progress['unlocked_location_ids'] as List?)?.cast<String>() ?? const [],
      );
      final currentId = progress['current_location_id'] as String?;

      final locations = locationsRaw.map((r) {
        final id = r['id']?.toString() ?? '';
        return LocInput(
          id: id,
          code: r['code']?.toString(),
          title: (r['title_ar'] ?? r['title_en'] ?? r['code'] ?? '').toString(),
          accent: r['accent_color']?.toString(),
          locked: unlocked.isNotEmpty && !unlocked.contains(id),
          current: id == currentId,
        );
      }).toList();

      if (locations.isEmpty) {
        throw StateError('No adventure locations returned');
      }

      final variant = resolveVariant(
        code: me?['base_code']?.toString(),
        hairColor: _parseHexColor(me?['hair_color']?.toString()),
      );

      final heartsRes = await _api.hearts();

      if (!mounted) return;
      setState(() {
        _world = buildWorld(locations);
        _weather = pickWeather();
        _rider = variant;
        _hearts = (heartsRes['hearts'] as num?)?.toInt() ?? 0;
        _heartsMax = (heartsRes['max'] as num?)?.toInt() ?? 5;
        final cur = _world!.books.firstWhere(
          (b) => b.current,
          orElse: () => _world!.books.first,
        );
        _px = cur.x;
        _py = cur.y + 150;
        _cam = Offset(_px, _py);
        _loaded = true;
      });
      AdventureAudio.instance.start();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loaded = true;
      });
      AdventureAudio.instance.start();
    }
  }

  void _onTick(Duration elapsed) {
    // Skip until the world has actually loaded — _world is late-init.
    if (!_loaded) return;

    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0) return;
    _time += dt;
    if (dt > 0.1) return; // skip huge frame gaps

    _updatePlayer(dt);
    _updateCamera(dt);
    _updateNearBook();
    if (mounted) setState(() {});
  }

  void _updatePlayer(double dt) {
    // Input vector — joystick if active, else zero.
    double ix = 0, iy = 0;
    if (_joyActive && _joyVec.distance > 0.001) {
      final len = _joyVec.distance;
      final capped = len > _joyMaxRadius ? _joyMaxRadius : len;
      final norm = capped / _joyMaxRadius;
      ix = (_joyVec.dx / len) * norm;
      iy = (_joyVec.dy / len) * norm;
    }

    // Accelerate — matches DRIFT_ACCEL / DRIFT_DAMP in constants.js.
    _vx += ix * AdventurePhysics.driftAccel * dt;
    _vy += iy * AdventurePhysics.driftAccel * dt;

    // Exponential damping
    final damping = math.exp(-AdventurePhysics.driftDamp * dt);
    _vx *= damping;
    _vy *= damping;

    // Clamp to MAX_SPEED
    final speed = math.sqrt(_vx * _vx + _vy * _vy);
    if (speed > AdventurePhysics.maxSpeed) {
      final k = AdventurePhysics.maxSpeed / speed;
      _vx *= k;
      _vy *= k;
    }

    _px += _vx * dt;
    _py += _vy * dt;

    // Clamp to world bounds.
    _px = clamp(_px, -200, (_world?.width ?? 2400) - 200);
    _py = clamp(_py, -400, 400);
  }

  void _updateCamera(double dt) {
    // Camera follows the player with a smooth catch-up.
    const k = 4.0;
    _cam = Offset(
      lerp(_cam.dx, _px, k * dt),
      lerp(_cam.dy, _py, k * dt),
    );
  }

  void _updateNearBook() {
    String? nearest;
    double bestDist = AdventurePhysics.reach;
    for (final b in (_world?.books ?? const <WorldBook>[])) {
      final dx = b.x - _px;
      final dy = b.y - _py;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < bestDist) {
        bestDist = d;
        nearest = b.id;
      }
    }
    _nearBookId = nearest;
  }

  // ── Gesture handling — joystick on the left half, tap on the right. ──
  void _onPanStart(DragStartDetails d) {
    _joyActive = true;
    _joyOrigin = d.localPosition;
    _joyVec = Offset.zero;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_joyActive) return;
    _joyVec = d.localPosition - _joyOrigin;
    setState(() {});
  }

  void _onPanEnd(DragEndDetails d) {
    _joyActive = false;
    _joyVec = Offset.zero;
    setState(() {});
  }

  void _onTapUp(TapUpDetails d) {
    // If near a book, enter its lesson. This is the same flow as
    // `triggerOpen(book)` in the web code.
    if (_nearBookId != null) {
      Navigator.pushNamed(
        context,
        '/school/lessons',
        arguments: {'lessonId': _nearBookId},
      );
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    AdventureAudio.instance.stop();
    // Restore status bar when leaving the world.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appPal = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _palette = isDark ? AdventurePalette.dark : AdventurePalette.light;

    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Color(0xFF8FB8D8),
        body: Center(child: DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.alertCircle, size: 48, color: Colors.black38),
                const SizedBox(height: 16),
                Text('Could not load adventure world',
                    style: TextStyle(fontWeight: FontWeight.bold, color: appPal.ink)),
                const SizedBox(height: 8),
                Text(_loadError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: appPal.slate, fontSize: 12)),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    setState(() { _loaded = false; _loadError = null; });
                    _loadWorld();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: appPal.paper,
      extendBody: true,
      extendBodyBehindAppBar: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onTapUp: _onTapUp,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: WorldPainter(
                      world: _world!,
                      palette: _palette,
                      camera: _cam,
                      playerX: _px,
                      playerY: _py,
                      time: _time,
                      viewportSize: size,
                      nearBookId: _nearBookId,
                      weather: _weather,
                      rider: _rider,
                      speed01: (math.sqrt(_vx * _vx + _vy * _vy) /
                              AdventurePhysics.maxSpeed)
                          .clamp(0.0, 1.0),
                    ),
                  ),
                ),
                // HUD
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  left: 12,
                  child: _IconBtn(
                    icon: LucideIcons.x,
                    palette: _palette,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                // Mute toggle
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  right: 88,
                  child: _IconBtn(
                    icon: _muted ? LucideIcons.volumeX : LucideIcons.volume2,
                    palette: _palette,
                    onTap: () async {
                      await showSoundPickerSheet(context);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                // Hearts indicator
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _palette.isDark
                          ? const Color(0xFF0A0818).withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _palette.goldBright.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.heart,
                            size: 14, color: Color(0xFFE11D48)),
                        const SizedBox(width: 6),
                        Text(
                          '$_hearts/$_heartsMax',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: _palette.isDark
                                ? _palette.parchment
                                : _palette.parchment,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Joystick knob overlay (visual feedback)
                if (_joyActive)
                  Positioned(
                    left: _joyOrigin.dx - 60,
                    top: _joyOrigin.dy - 60,
                    child: IgnorePointer(
                      child: _JoystickRing(
                        knob: _joyVec,
                        maxRadius: _joyMaxRadius,
                        palette: _palette,
                      ),
                    ),
                  ),
                // Prompt when near a book
                if (_nearBookId != null)
                  Positioned(
                    bottom: 100,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _NearPrompt(palette: _palette),
                    ),
                  ),

                // Medallion row — passport, inventory, quests, avatar, change book
                PositionedDirectional(
                  bottom: 24,
                  start: 24,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Medallion(
                        icon: LucideIcons.map,
                        label: 'Map',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/passport'),
                      ),
                      const SizedBox(width: 10),
                      _Medallion(
                        icon: LucideIcons.package,
                        label: 'Items',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/inventory'),
                      ),
                      const SizedBox(width: 10),
                      _Medallion(
                        icon: LucideIcons.listChecks,
                        label: 'Quests',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/quests'),
                      ),
                      const SizedBox(width: 10),
                      _Medallion(
                        icon: LucideIcons.userCircle,
                        label: 'Avatar',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/avatar'),
                      ),
                      const SizedBox(width: 10),
                      _Medallion(
                        icon: LucideIcons.libraryBig,
                        label: 'Shelf',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/shelf'),
                      ),
                      const SizedBox(width: 10),
                      _Medallion(
                        icon: LucideIcons.bookOpenText,
                        label: 'Focus',
                        palette: _palette,
                        onTap: _changeBook,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.palette, required this.onTap});
  final IconData icon;
  final AdventurePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.isDark
          ? const Color(0xFF0A0818).withValues(alpha: 0.7)
          : Colors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20,
              color: palette.isDark ? palette.parchment : palette.parchment),
        ),
      ),
    );
  }
}

class _JoystickRing extends StatelessWidget {
  const _JoystickRing({
    required this.knob,
    required this.maxRadius,
    required this.palette,
  });
  final Offset knob;
  final double maxRadius;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    final len = knob.distance;
    final capped = len > maxRadius ? maxRadius : len;
    final unit = len > 0 ? knob / len : Offset.zero;
    final knobPos = unit * capped;

    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(
                  color: palette.goldBright.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
            ),
          ),
          Center(
            child: Transform.translate(
              offset: knobPos,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.goldBright.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NearPrompt extends StatelessWidget {
  const _NearPrompt({required this.palette});
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: palette.isDark
            ? const Color(0xFF0A0818).withValues(alpha: 0.85)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.goldBright.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.pointer, size: 16, color: palette.gold),
          const SizedBox(width: 8),
          Text(
            'Tap to open',
            style: TextStyle(
              color: palette.isDark ? palette.parchment : palette.parchment,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}


Color? _parseHexColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? null : Color(n);
}


/// Small rounded button used in the world HUD medallion row.
class _Medallion extends StatelessWidget {
  const _Medallion({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final AdventurePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = palette.isDark;
    final bg = isDark
        ? const Color(0xFF0A0818).withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.88);
    final fg = isDark ? palette.parchment : palette.parchment;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      elevation: 2,
      shadowColor: Colors.black26,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: palette.goldBright.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
