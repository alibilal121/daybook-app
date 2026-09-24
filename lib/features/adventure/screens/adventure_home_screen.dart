import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/scheduler.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../services/adventure_api.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';
import '../world/constants.dart';
import '../world/morning.dart';
import '../world/world_model.dart';

// Sky palette — top-level so child widgets can use them
const _sky0 = Color(0xFF8FB8D8);
const _gold = Color(0xFFB8862F);
const _goldLit = Color(0xFFD4A843);
const _ink = Color(0xFF241A0E);

/// Mobile-first Adventure home — matches the shape of erydu.com/adventure
/// but laid out for a phone.
class AdventureHomeScreen extends StatefulWidget {
  const AdventureHomeScreen({super.key});
  @override
  State<AdventureHomeScreen> createState() => _AdventureHomeScreenState();
}

class _AdventureHomeScreenState extends State<AdventureHomeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _book;
  bool _loading = true;
  String? _error;

  int _hearts = 0;
  int _heartsMax = 5;
  int _gems = 0;
  int _bagCount = 0;
  int _xp = 0;
  int _atlasPassed = 0;
  int _atlasTotal = 0;
  int _stepsPassed = 0;
  int _stepsTotal = 0;
  RiderVariant _rider = seeker;

  late final Ticker _ticker;
  double _time = 0;
  final _scroll = ScrollController();

  // Ported sky scene — clouds + birds, deterministic from mulberry32.
  // React builds this once via buildWorld([], null) inside SkyBackdrop.
  late final WorldData _scene = buildWorld(const []);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(
      (d) => setState(() => _time = d.inMilliseconds / 1000.0),
    )..start();
    _load();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final world = await api.worldTree();
      debugPrint('[adventure-home] world-tree books: ${(world['books'] as List?)?.length ?? 0}');
      final av = await api.myAvatar();
      debugPrint('[adventure-home] avatar: $av');
      final quests = await api.listQuests();
      debugPrint('[adventure-home] quests: ${quests.length}');

      final books = (world['books'] as List?)?.cast<Map>() ?? const [];
      if (books.isEmpty) {
        if (mounted) {
          setState(() {
            _error = 'no_books';
            _loading = false;
          });
        }
        return;
      }

      // worldTree already returns gates, units, currentGateId and progress
      // for every book — the second /books/:id/gates fetch is redundant
      // (and 404s for terms with no adventure_locations row, whose ids are
      // synthetic: 'book-{term_id}').
      //
      // Pick order:
      //   1. the balance target — the book the system flagged as behind
      //   2. the first book that actually has published gates
      //   3. the first book
      Map<String, dynamic>? balancePick;
      for (final b in books) {
        final bm = Map<String, dynamic>.from(b);
        if (bm['is_balance_target'] == true) {
          balancePick = bm;
          break;
        }
      }
      final picked = balancePick ??
          books
              .map((b) => Map<String, dynamic>.from(b))
              .firstWhere(
                (b) => ((b['gates'] as List?)?.isNotEmpty ?? false),
                orElse: () => Map<String, dynamic>.from(books.first),
              );

      final full = picked;
      debugPrint('[adventure-home] picked ${full['id']} '
          'gates=${(full['gates'] as List?)?.length ?? 0} '
          'current=${full['currentGateId']}');

      if (!mounted) return;
      int hearts = 0;
      int heartsMax = 5;
      try {
        final r = await context.read<ApiClient>().get('/adventure/hearts');
        final h = Map<String, dynamic>.from(r.data as Map);
        hearts = (h['hearts'] as num?)?.toInt() ?? 0;
        heartsMax = (h['max'] as num?)?.toInt() ?? 5;
      } catch (_) {}

      int bagCount = 0;
      try {
        final inv = await api.getInventory();
        bagCount = inv.length;
      } catch (_) {}

      final gates = (full['gates'] as List?)?.cast<Map>() ?? const [];
      final passedGates = gates.where((g) => g['passed'] == true).length;

      // Read the stored rider choice BEFORE setState — awaits can't live
      // inside the setState callback (it's not async).
      final prefs = await SharedPreferences.getInstance();
      final storedVariant = prefs.getString('adventure_rider');
      final nextRider = resolveVariant(
        variantKey: storedVariant,
        code: av?['base_code']?.toString(),
      );

      if (!mounted) return;
      setState(() {
        _book = full;
        _hearts = hearts;
        _heartsMax = heartsMax;
        _gems = (av?['gems'] as num?)?.toInt() ?? 0;
        _bagCount = bagCount;
        _xp = (av?['xp'] as num?)?.toInt() ?? 0;
        _atlasPassed = quests.where((q) => q['claimed'] == true).length;
        _atlasTotal = quests.length;
        _stepsPassed = passedGates;
        _stepsTotal = gates.length;
        _rider = nextRider;
        _loading = false;
      });

      // Center the current gate once the frame has laid out
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _centerOnCurrentGate();
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _centerOnCurrentGate() {
    if (!_scroll.hasClients) return;
    final gates = (_book?['gates'] as List?)?.cast<Map>() ?? const [];
    int currentIndex = 0;
    for (var i = 0; i < gates.length; i++) {
      final g = gates[i];
      if (g['passed'] != true) {
        currentIndex = i;
        break;
      }
    }
    const tileW = 130.0;
    final target = (currentIndex * tileW) - 60;
    _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  Future<void> _openGate(Map<String, dynamic> g) async {
    final unlocked = g['unlocked'] == true || g['passed'] == true;
    if (!unlocked) return;
    final lessonId = g['lesson_id']?.toString();
    if (lessonId == null) return;
    await Navigator.pushNamed(
      context,
      '/adventure/gate',
      arguments: {'lessonId': lessonId, 'bookId': _book?['id']?.toString()},
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final mq = MediaQuery.of(context);
    final topInset = mq.padding.top;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final skyPalette =
        isDark ? AdventurePalette.dark : AdventurePalette.light;

    if (_loading) {
      final topInset = MediaQuery.of(context).padding.top;
      final bottomInset = MediaQuery.of(context).padding.bottom;
      return Scaffold(
        backgroundColor: _sky0,
        body: DbShimmer(
          child: Stack(
            children: [
              // Stat strip + round buttons
              Positioned(
                top: topInset + 12,
                left: 12,
                right: 12,
                child: const Row(
                  children: [
                    Expanded(
                      child: DbSkeletonBox(height: 64, radius: 10),
                    ),
                    SizedBox(width: 8),
                    DbSkeletonCircle(size: 42),
                    SizedBox(width: 8),
                    DbSkeletonCircle(size: 42),
                  ],
                ),
              ),
              // Gate track
              Positioned(
                top: topInset + 130,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    5,
                    (_) => const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DbSkeletonCircle(size: 56),
                        SizedBox(height: 8),
                        DbSkeletonBox(width: 60, height: 10),
                      ],
                    ),
                  ),
                ),
              ),
              // Bottom medallion row
              Positioned(
                left: 12,
                right: 12,
                bottom: bottomInset + 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children:
                      List.generate(5, (_) => const DbSkeletonCircle(size: 52)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null || _book == null) {
      final isNoBooks = _error == 'no_books';
      return Scaffold(
        backgroundColor: _sky0,
        body: DbEmptyState(
          icon: LucideIcons.bookOpen,
          title: isNoBooks
              ? (isAr ? 'اختر صفّك أولاً' : context.t('auto.pick_your_grade_first'))
              : (isAr ? 'الأطلس صامت' : context.t('adv.atlasSilent')),
          body: isNoBooks
              ? (isAr ? 'لا توجد كتب بعد.' : context.t('auto.no_books_are_published_yet'))
              : (_error ?? ''),
          actionLabel: isNoBooks
              ? (isAr ? 'المدرسة' : context.t('auto.go_to_school'))
              : (isAr ? 'حاول مجدداً' : context.t('common.retry')),
          onAction: () {
            if (isNoBooks) {
              Navigator.pushNamed(context, '/school');
            } else {
              setState(() {
                _loading = true;
                _error = null;
              });
              _load();
            }
          },
        ),
      );
    }

    final gates = (_book!['gates'] as List?)?.cast<Map>() ?? const [];

    return Scaffold(
      body: Stack(
        children: [
          // Sky — ported from morning.js, theme-aware
          Positioned.fill(
            child: CustomPaint(
              painter: _HomeSkyPainter(
                t: _time,
                scene: _scene,
                palette: skyPalette,
              ),
            ),
          ),

          // Gate track — sits in the middle band of the screen
          Positioned(
            top: topInset + 110,
            left: 0,
            right: 0,
            height: 220,
            child: _buildGateTrack(gates, isAr),
          ),

          // Hero rider — always visible when there is no current gate
          // (empty book, all passed, or none unlocked).
          if (!gates.any((g) =>
              g['passed'] != true && g['unlocked'] == true))
            Positioned(
              top: topInset + 120,
              left: 0,
              right: 0,
              height: 200,
              child: IgnorePointer(
                child: Center(
                  child: SizedBox(
                    width: 160,
                    height: 200,
                    child: CustomPaint(
                      painter: _RiderPainter(rider: _rider, time: _time),
                    ),
                  ),
                ),
              ),
            ),

          // Top: stat card + back/music
          Positioned(
            top: topInset + 12,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Expanded(child: _StatStrip(
                  isAr: isAr,
                  hearts: _hearts,
                  heartsMax: _heartsMax,
                  atlasPassed: _atlasPassed,
                  atlasTotal: _atlasTotal,
                  stepsPassed: _stepsPassed,
                  stepsTotal: _stepsTotal,
                  gems: _gems,
                  xp: _xp,
                )),
                const SizedBox(width: 8),
                _RoundBtn(
                  icon: isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                _RoundBtn(
                  icon: LucideIcons.music,
                  onTap: () => Navigator.pushNamed(context, '/adventure/shelf'),
                ),
              ],
            ),
          ),

          // Bottom: medallion row
          Positioned(
            left: 12,
            right: 12,
            bottom: mq.padding.bottom + 16,
            child: _MedallionRow(
              itemCount: _bagCount,
              atlasPassed: _atlasPassed,
              onTap: (route) {
                Navigator.pushNamed(context, route).then((_) {
                  if (mounted) _load();
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGateTrack(List<Map> gates, bool isAr) {
    const tileW = 130.0;
    const padH = 80.0;

    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: padH),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            // Dashed connector line
            Positioned(
              left: 0,
              right: 0,
              top: 130,
              child: CustomPaint(
                size: Size(gates.length * tileW + padH * 2, 2),
                painter: _DashPainter(color: _gold.withValues(alpha: 0.55)),
              ),
            ),
            // Gate bubbles
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < gates.length; i++)
                  SizedBox(
                    width: tileW,
                    child: _GateBubble(
                      gate: Map<String, dynamic>.from(gates[i]),
                      isAr: isAr,
                      time: _time,
                      rider: _rider,
                      onTap: () => _openGate(Map<String, dynamic>.from(gates[i])),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Sky — ported from SkyBackdrop.jsx + morning.js
//
//  Light mode: pale gradient, sun bloom, god-rays, clouds, birds.
//  Dark mode:  deep navy gradient, no sun, twinkling stars.
//  Theme comes from Theme.of(context).brightness — same as React's
//  useTheme() → 'system' | 'dark' | 'light' resolution.
// ═══════════════════════════════════════════════════════════════════
class _HomeSkyPainter extends CustomPainter {
  _HomeSkyPainter({
    required this.t,
    required this.scene,
    required this.palette,
  });

  final double t;
  final WorldData scene;
  final AdventurePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    // Sky gradient + sun + god-rays (morning.dart)
    drawSky(canvas, size.width, size.height, Offset.zero, t, palette);

    if (palette.isDark) {
      // Night: only stars. Matches SkyBackdrop.jsx when isDark.
      drawStars(canvas, size.width, size.height, Offset.zero, t);
    } else {
      // Day: clouds, then birds in two layers (far + near),
      // matching SkyBackdrop.jsx's calls.
      drawClouds(canvas, size.width, size.height, Offset.zero, t, scene.clouds);

      final far = scene.flocks.where((f) => f.depth < 0.5).toList();
      final near = scene.flocks.where((f) => f.depth >= 0.5).toList();

      drawBirds(canvas, size.width, size.height, Offset.zero, t, far);
      drawBirds(canvas, size.width, size.height, Offset.zero, t, near);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeSkyPainter old) =>
      old.t != t || old.palette.isDark != palette.isDark;
}

// ═══════════════════════════════════════════════════════════════════
//  Stat strip
// ═══════════════════════════════════════════════════════════════════
class _StatStrip extends StatelessWidget {
  const _StatStrip({
    required this.isAr,
    required this.hearts,
    required this.heartsMax,
    required this.atlasPassed,
    required this.atlasTotal,
    required this.stepsPassed,
    required this.stepsTotal,
    required this.gems,
    required this.xp,
  });

  final bool isAr;
  final int hearts, heartsMax, atlasPassed, atlasTotal;
  final int stepsPassed, stepsTotal, gems, xp;

  @override
  Widget build(BuildContext context) {
    final pct = stepsTotal == 0 ? 0.0 : stepsPassed / stepsTotal;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _stat(context.t('adv.xp'), '$xp', true),
                _chev(),
                _stat(isAr ? 'جواهر' : context.t('adv.gems'), '$gems', true),
                _chev(),
                _stat(isAr ? 'خطوات' : context.t('adv.steps'), '$stepsPassed/$stepsTotal', false),
                _chev(),
                _stat(isAr ? 'أطلس' : context.t('adv.atlas'), '$atlasPassed/$atlasTotal', false),
                _chev(),
                _stat(isAr ? 'قلوب' : context.t('adventure.hearts'), '$hearts/$heartsMax', false),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 3,
              backgroundColor: _gold.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation(_goldLit),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, bool gold) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 8.5,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: _gold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            height: 1.0,
            color: gold ? _goldLit : _ink,
          ),
        ),
      ],
    );
  }

  Widget _chev() => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Icon(LucideIcons.chevronRight, size: 11, color: Color(0x66B8862F)),
      );
}

// ═══════════════════════════════════════════════════════════════════
//  Gate bubble — one tile
// ═══════════════════════════════════════════════════════════════════
class _GateBubble extends StatelessWidget {
  const _GateBubble({
    required this.gate,
    required this.isAr,
    required this.time,
    required this.rider,
    required this.onTap,
  });

  final Map<String, dynamic> gate;
  final bool isAr;
  final double time;
  final RiderVariant rider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final passed = gate['passed'] == true;
    final unlocked = gate['unlocked'] == true;
    final isCurrent = !passed && unlocked;

    final index = (gate['index'] as num?)?.toInt() ?? 1;
    final title = (isAr ? gate['title_ar'] : gate['title_en'])?.toString() ??
        gate['title_en']?.toString() ??
        'Gate $index';

    Color bg;
    Color border;
    Widget body;

    if (passed) {
      bg = const Color(0xFF7CB39A);
      border = const Color(0xFF4C8A72);
      body = const Icon(LucideIcons.check, size: 22, color: Colors.white);
    } else if (isCurrent) {
      bg = const Color(0xFFFFFDF6);
      border = _goldLit;
      body = Text(
        '$index',
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
      );
    } else {
      bg = const Color(0xFF2A2620);
      border = const Color(0xFF1A1510);
      body = const Icon(
        LucideIcons.lock,
        size: 18,
        color: Color(0xFFB0A690),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Character stands above the current gate
        SizedBox(
          height: 70,
          child: isCurrent
              ? CustomPaint(
                  size: const Size(80, 70),
                  painter: _RiderPainter(rider: rider, time: time),
                )
              : null,
        ),
        const SizedBox(height: 4),

        // Bubble
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: border, width: 3),
                boxShadow: [
                  if (isCurrent)
                    BoxShadow(
                      color: _goldLit.withValues(alpha: 0.55),
                      blurRadius: 18,
                      spreadRadius: 3,
                    ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: body,
            ),
            Positioned(
              bottom: -8,
              child: CustomPaint(
                size: const Size(14, 10),
                painter: _TriPainter(fill: bg, border: border),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Label
        SizedBox(
          width: 118,
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _ink,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _TriPainter extends CustomPainter {
  _TriPainter({required this.fill, required this.border});
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(1, 0)
      ..lineTo(size.width - 1, 0)
      ..lineTo(size.width / 2, size.height - 1)
      ..close();
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _TriPainter old) =>
      old.fill != fill || old.border != border;
}

class _DashPainter extends CustomPainter {
  _DashPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 1), Offset(x + 5, 1), paint);
      x += 11;
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.color != color;
}

// ═══════════════════════════════════════════════════════════════════
//  Rider painter — draws on the current gate
// ═══════════════════════════════════════════════════════════════════
class _RiderPainter extends CustomPainter {
  _RiderPainter({required this.rider, required this.time});
  final RiderVariant rider;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    // Fit rider into the box. Rig is ~40 units tall centered near y=0.
    final scale = size.height / 90;
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.92);
    canvas.scale(scale, scale);

    // Build a small fading trail
    final trail = <Offset>[];
    for (var i = 0; i < 6; i++) {
      trail.add(Offset(-16.0 - i * 2, 4 + math.sin(time + i * 0.4) * 1.5));
    }

    drawBroomrider(
      canvas,
      0,
      0,
      time,
      0,
      0.35,
      variant: rider,
      trail: trail,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RiderPainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════
//  Round buttons
// ═══════════════════════════════════════════════════════════════════
class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: _gold),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Medallion row — bottom bar
// ═══════════════════════════════════════════════════════════════════
class _MedallionRow extends StatelessWidget {
  const _MedallionRow({
    required this.itemCount,
    required this.atlasPassed,
    required this.onTap,
  });

  final int itemCount;
  final int atlasPassed;
  final void Function(String route) onTap;

  @override
  Widget build(BuildContext context) {
    final items = <_MedalData>[
      _MedalData(LucideIcons.map, context.t('auto.map'), '/adventure/passport'),
      _MedalData(LucideIcons.shoppingBag, context.t('auto.items'), '/adventure/inventory', badge: itemCount),
      _MedalData(LucideIcons.listChecks, context.t('adv.quests'), '/adventure/quests', badge: atlasPassed),
      _MedalData(LucideIcons.userCircle, context.t('auto.avatar'), '/adventure/avatar'),
      _MedalData(LucideIcons.library, context.t('auto.shelf'), '/adventure/shelf'),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final m in items) _Medal(data: m, onTap: () => onTap(m.route)),
      ],
    );
  }
}

class _MedalData {
  final IconData icon;
  final String label;
  final String route;
  final int badge;
  _MedalData(this.icon, this.label, this.route, {this.badge = 0});
}

class _Medal extends StatelessWidget {
  const _Medal({required this.data, required this.onTap});
  final _MedalData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _gold.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(data.icon, size: 22, color: _ink),
              ),
              if (data.badge > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: _goldLit,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      data.badge > 99 ? '99+' : '${data.badge}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            data.label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: _ink,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
