import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../theme/app_theme.dart';
import 'constants.dart';
import 'math_utils.dart';
import 'world_model.dart';
import 'world_painter.dart';
import 'cosmetic_styles.dart';
import 'opening_overlay.dart';
import 'weather.dart';
import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import 'world_api.dart';
import 'broomrider/br_variants.dart';
import 'materials.dart';
import 'choose_stage_screen.dart';
import 'adventure_audio.dart';
import '../widgets/sound_picker_sheet.dart';

class AdventureWorldScreen extends StatefulWidget {
  const AdventureWorldScreen({super.key});

  @override
  State<AdventureWorldScreen> createState() => _AdventureWorldScreenState();
}

class _AdventureWorldScreenState extends State<AdventureWorldScreen>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  // World state
  WorldData? _world;
  WeatherKind _weather = WeatherKind.clear;
  late final AdventureWorldApi _api;
  bool _loaded = false;
  String? _loadError;
  RiderVariant _rider = seeker;
  int _hearts = 0;
  int _heartsMax = 5;
  bool _showNoHearts = false;
  String? _lockedHintEn;
  String? _lockedHintAr;
  Timer? _lockedHintTimer;
  int _heartsRefillMinutes = 30;
  AdventurePalette _palette = AdventurePalette.light;

  // Chosen material + merged gates
  String? _chosenMaterialId;
  List<WorldGate> _chosenGates = const [];
  String? _currentGateId;
  int _questCount = 0;
  int _bagCount = 0;
  String _baseCode = 'boy';
  int _xp = 0;
  int _gems = 0;
  int _steps = 0;
  int _atlasUnlocked = 0;
  int _atlasTotal = 0;

  // Per-frame render state — the painter repaints via this notifier.
  final WorldFrame _frame = WorldFrame();

  /// Captured once at _loadWorld entry. Using MediaQuery.of(context)
  /// inside the async body trips use_build_context_synchronously.
  double _viewportWidth = 400;

  // Input — joystick state.
  bool _joyActive = false;
  Offset _joyOrigin = Offset.zero;
  Offset _joyVec = Offset.zero;
  static const double _joyMaxRadius = 60;

  // Physics tuning.
  static const double _inputDeadzone = 0.08;
  static const double _driftBoost = 1.8;
  static const double _speedCapMultiplier = 1.6;
  static const double _worldMarginX = 60;
  static const double _worldBoundY = 900;
  static const double _fallbackWorldWidth = 2400;

  // Camera tuning.
  static const double _cameraLookahead = 0.22;
  static const double _cameraCatchup = 3.4;


  bool _worldLoadStarted = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _api = AdventureWorldApi(context.read<ApiClient>());
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery is only safe to read from didChangeDependencies onward —
    // calling it in initState trips `dependOnInheritedWidgetOfExactType`.
    _viewportWidth = MediaQuery.of(context).size.width;
    if (!_worldLoadStarted) {
      _worldLoadStarted = true;
      _loadWorld();
    }
  }

  Future<void> _changeBook() async {
    try {
      final locs = await _api.locations();
      final books = locs
          .map((r) => ChooseBook(
                id: r['id'].toString(),
                titleEn: r['title_en']?.toString(),
                titleAr: r['title_ar']?.toString(),
                subjectCode: r['subject_code']?.toString(),
                accent: _parseHexColor(r['accent_color']?.toString()) ??
                    const Color(0xFFE8C87A),
                bob: (r['rank_order'] as num?)?.toDouble() ?? 0,
              ))
          .toList();
      if (!mounted) return;
      final picked = await Navigator.of(context).pushNamed(
        '/adventure/choose',
        arguments: {
          'baseCode': _baseCode,
          'locations': books,
          'selectedId': _chosenMaterialId,
          'rider': _rider,
        },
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
      // 1. If no book is stored, show the chooser first.
      final stored = await readStoredMaterial();
      if (stored == null && mounted) {
        final locs = await _api.locations();
        final books = locs
            .map((r) => ChooseBook(
                  id: r['id'].toString(),
                  titleEn: r['title_en']?.toString(),
                  titleAr: r['title_ar']?.toString(),
                  subjectCode: r['subject_code']?.toString(),
                  accent: _parseHexColor(r['accent_color']?.toString()) ??
                      const Color(0xFFE8C87A),
                  bob: (r['rank_order'] as num?)?.toDouble() ?? 0,
                ))
            .toList();

        if (books.isEmpty) {
          throw StateError('No adventure books to choose from');
        }

        if (!mounted) return;
        final picked = await Navigator.of(context).pushNamed(
          '/adventure/choose',
          arguments: {
          'baseCode': _baseCode,
          'locations': books,
          'selectedId': _chosenMaterialId,
        },
        );

        if (picked is String && picked.isNotEmpty) {
          await storeMaterial(picked);
        } else {
          if (mounted) Navigator.of(context).pop();
          return;
        }
      }

      final storedMaterial = await readStoredMaterial();

      // 2. Normal load.
      final results = await Future.wait<dynamic>([
        _api.locations(),
        _api.progress(),
        _api.me(),
      ]);

      final locationsRaw = results[0] as List<Map<String, dynamic>>;
      final progress = results[1] as Map<String, dynamic>;
      final me = results[2] as Map<String, dynamic>?;

      final unlocked = Set<String>.from(
        (progress['unlocked_location_ids'] as List?)?.cast<String>() ??
            const [],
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

      debugPrint('[ids] storedMaterial=$storedMaterial');
      debugPrint('[ids] locations ids=${locations.map((l) => l.id).toList()}');
      debugPrint('[ids] locations codes=${locations.map((l) => l.code).toList()}');
      final baseCode = me?['base_code']?.toString() ?? 'boy';
      // Same rider the Avatar Customize screen shows — reads equipped
      // hair / top / bottom, and the stored variant key.
      final cosmetics = await _api.listCosmetics();
      final prefsForRider = await SharedPreferences.getInstance();
      final storedRiderKey = prefsForRider.getString('adventure_rider');
      final variant = buildRiderFromAvatar(
        avatar: me,
        cosmetics: cosmetics,
        riderKey: storedRiderKey,
      );

      // 3. Merge gates from world-tree.
      final merged = await _loadChosenGates(storedMaterial);
      debugPrint('[load] merged -> id=${merged?.id} '
        'gates=${merged?.gates.length} current=${merged?.currentGateId}');

      // 4. Hearts.
      Map<String, dynamic> heartsRes = const {'hearts': 0, 'max': 5};
      try {
        heartsRes = await _api.hearts();
      } catch (_) {}

      // 5. Build the world — one book only (matches React).
      //    If a subject is chosen, the world contains exactly that one
      //    merged subject. Otherwise, show all locations so the user can
      //    pick from the world map.
      final List<LocInput> focus;
      if (merged != null) {
        focus = <LocInput>[
          LocInput(
            id: merged.id,
            code: merged.id,
            title: merged.titleEn.isNotEmpty
                ? merged.titleEn
                : merged.titleAr,
            accent: merged.color,
            locked: false,
            current: true,
          ),
        ];
      } else {
        focus = locations;
      }

      final world = buildWorld(focus);

      if (merged != null && merged.gates.isNotEmpty) {
        world.books.first.gates = merged.gates;
        world.books.first.currentGateId = merged.currentGateId;
      }

      final targetBook = world.books.first;

      double startX = targetBook.x;
      double startY = targetBook.y + 150;
      var curIdx = -1;

      final startGateId = merged?.currentGateId;
      if (merged != null && startGateId != null) {
        curIdx = merged.gates
            .indexWhere((g) => g.lessonId == startGateId);
        if (curIdx >= 0) {
          startX = targetBook.x +
              AdventureGateGeom.startX +
              curIdx * AdventureGateGeom.spacingFor(_viewportWidth);
          startY =
              targetBook.y + math.sin(curIdx / AdventureGateGeom.wavePer) * AdventureGateGeom.waveAmp - 50;
        }
      }

      debugPrint('[load] world.books=${world.books.length} '
        'firstBook.id=${world.books.first.id} '
        'firstBook.gates=${world.books.first.gates.length} '
        'firstBook.currentGateId=${world.books.first.currentGateId}');
      debugPrint('[load] _chosenMaterialId will be=${merged?.id ?? storedMaterial}');
      // Badge counts for the right rail (React: questCount, bagCount)
      int questCount = 0;
      int bagCount = 0;
      try {
        final qs = await _api.quests();
        questCount = qs.where((q) =>
            q['claimed'] != true && q['complete'] == true).length;
      } catch (_) {}
      try {
        final inv = await _api.inventory();
        bagCount = inv.length;
      } catch (_) {}
      debugPrint('[counts] quests=$questCount bag=$bagCount');

      final statXp = (me?['xp'] as num?)?.toInt() ?? 0;
      final statGems = (me?['gems'] as num?)?.toInt() ?? 0;
      final statSteps =
          (progress['steps_within_segment'] as num?)?.toInt() ?? 0;
      final statAtlasUnlocked = unlocked.length;
      final statAtlasTotal = locations.length;

      debugPrint('[start] curIdx=$curIdx startX=$startX startY=$startY '
        'bookX=${targetBook.x} bookY=${targetBook.y} '
        'currentGateId=$_currentGateId');
      if (!mounted) return;
      setState(() {
        _world = world;
        _weather = pickWeather();
        _rider = variant;
        _hearts = (heartsRes['hearts'] as num?)?.toInt() ?? 0;
        _heartsMax = (heartsRes['max'] as num?)?.toInt() ?? 5;
        _questCount = questCount;
        _bagCount = bagCount;
        _baseCode = baseCode;
        _xp = statXp;
        _gems = statGems;
        _steps = statSteps;
        _atlasUnlocked = statAtlasUnlocked;
        _atlasTotal = statAtlasTotal;
        _chosenMaterialId = merged?.id ?? storedMaterial;
        _chosenGates = merged?.gates ?? const [];
        _currentGateId = merged?.currentGateId;

        _frame.px = startX;
        _frame.py = startY;
        _frame.cam = Offset(startX, startY);
        _frame.vx = 0;
        _frame.vy = 0;
        _frame.time = 0;
        _frame.nearBookId = null;
        _frame.speed01 = 0;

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

  Future<_MergedGates?> _loadChosenGates(String? chosenMaterial) async {
    debugPrint('[tree] ==== _loadChosenGates($chosenMaterial) ====');
    if (chosenMaterial == null) { debugPrint('[tree] null, bail'); return null; }
    try {
      final tree = await _api.worldTree();
      debugPrint('[tree] tree.keys=${tree.keys.toList()}');
      final books = tree['books'] as List? ?? const [];
      debugPrint('[tree] books.length=${books.length}');
      for (var i = 0; i < books.length && i < 8; i++) {
        final b = books[i];
        if (b is Map) {
          debugPrint('[tree] book[$i] id=${b['id']} '
            'subject_id=${b['subject_id']} '
            'subject_name_en=${b['subject_name_en']} '
            'gates=${(b['gates'] as List?)?.length ?? 0}');
        }
      }

      // Group by subject_id (fall back to subject_name_en, then id).
      final bySubject = <String, Map<String, dynamic>>{};
      for (final raw in books) {
        if (raw is! Map) continue;
        final bm = Map<String, dynamic>.from(raw);
        final key =
            (bm['subject_id'] ?? bm['subject_name_en'] ?? bm['id']).toString();

        bySubject.putIfAbsent(
          key,
          () => <String, dynamic>{
            'id': key,
            'title_en': bm['subject_name_en'] ?? bm['title_en'] ?? '',
            'title_ar': bm['subject_name_ar'] ?? bm['title_ar'] ?? '',
            'color': bm['subject_color'] ?? bm['accent_color'] ?? '#3B82F6',
            'bookIds': <String>{},
            'gates': <Map<String, dynamic>>[],
            'currentGateId': null,
          },
        );
        final s = bySubject[key]!;
        final bookId = bm['id']?.toString();
        if (bookId != null && bookId.isNotEmpty) {
          (s['bookIds'] as Set<String>).add(bookId);
        }
        for (final g in (bm['gates'] as List? ?? const [])) {
          if (g is Map) {
            (s['gates'] as List).add(Map<String, dynamic>.from(g));
          }
        }
        if (s['currentGateId'] == null && bm['currentGateId'] != null) {
          s['currentGateId'] = bm['currentGateId'];
        }
      }

      debugPrint('[tree] bySubject.keys=${bySubject.keys.toList()}');
      // Match chosenMaterial — subject id, book id, or substring.
      Map<String, dynamic>? merged = bySubject[chosenMaterial];
      if (merged == null) {
        for (final s in bySubject.values) {
          final ids = s['bookIds'] as Set<String>;
          if (ids.contains(chosenMaterial)) {
            merged = s;
            break;
          }
        }
      }
      if (merged == null) {
        for (final s in bySubject.values) {
          if ((s['id'] as String).contains(chosenMaterial)) {
            merged = s;
            break;
          }
        }
      }
      debugPrint('[tree] matched.key=${merged?['id']} '
        'rawGates=${(merged?['gates'] as List?)?.length}');
      if (merged == null) { debugPrint('[tree] NO MATCH — bail'); return null; }

      final rawGates = merged['gates'] as List<Map<String, dynamic>>;

      // Re-index gates 1..N and re-derive unlocked.
      final mergedGates = <WorldGate>[];
      for (var i = 0; i < rawGates.length; i++) {
        final g = rawGates[i];
        final prevPassed =
            i == 0 ? true : (rawGates[i - 1]['passed'] == true);
        final blockedByRaw = g['blockedBy'];
        final crossBlocked = blockedByRaw is Map &&
            blockedByRaw['type'] == 'cross_book_wave';
        final isUnlocked = crossBlocked ? false : prevPassed;

        mergedGates.add(WorldGate(
          lessonId: (g['lesson_id'] ?? '').toString(),
          index: i + 1,
          titleEn: (g['title_en'] ?? '').toString(),
          titleAr: (g['title_ar'] ?? '').toString(),
          passed: g['passed'] == true,
          unlocked: isUnlocked,
          blockedBy: blockedByRaw is Map
              ? Map<String, dynamic>.from(blockedByRaw)
              : null,
        ));
      }

      // Current gate: first unlocked-not-passed.
      String? currentGateId;
      for (final g in mergedGates) {
        if (!g.passed && g.unlocked) {
          currentGateId = g.lessonId;
          break;
        }
      }

      // Debug: why is current null? Show the first few gates.
      for (var i = 0; i < mergedGates.length && i < 4; i++) {
        final g = mergedGates[i];
        debugPrint('[gate $i] id=${g.lessonId} passed=${g.passed} '
            'unlocked=${g.unlocked} blockedBy=${g.blockedBy?['type']}');
      }

      // Fallback: if no upcoming gate exists (all blocked or all passed),
      // try the last passed gate so the rider lands on the frontier.
      String? riderStartGateId = currentGateId;
      if (riderStartGateId == null) {
        for (var i = mergedGates.length - 1; i >= 0; i--) {
          if (mergedGates[i].passed) {
            riderStartGateId = mergedGates[i].lessonId;
            debugPrint('[tree] no current, fallback to last passed: '
                '$riderStartGateId');
            break;
          }
        }
      }

      debugPrint('[tree] RETURN id=${merged['id']} '
        'gates=${mergedGates.length} current=$currentGateId');
      return _MergedGates(
        id: (merged['id'] ?? '').toString(),
        titleEn: (merged['title_en'] ?? '').toString(),
        titleAr: (merged['title_ar'] ?? '').toString(),
        color: (merged['color'] ?? '#3B82F6').toString(),
        gates: mergedGates,
        currentGateId: riderStartGateId,
      );
    } catch (e, st) {
      debugPrint('[tree] EXCEPTION $e\n$st');
      return null;
    }
  }

  void _onTick(Duration elapsed) {
    if (!_loaded) return;

    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0) return;
    _frame.time += dt;
    if (dt > 0.1) return;

    _updatePlayer(dt);
    _updateCamera(dt);
    _updateNearBook(dt);

    final speed =
        math.sqrt(_frame.vx * _frame.vx + _frame.vy * _frame.vy);
    _frame.speed01 = (speed / AdventurePhysics.maxSpeed).clamp(0.0, 1.0);

    _frame.publish();
  }

  void _updatePlayer(double dt) {
    double ix = 0, iy = 0;
    if (_joyActive) {
      ix = _joyVec.dx / _joyMaxRadius;
      iy = _joyVec.dy / _joyMaxRadius;
    }

    final mag = math.sqrt(ix * ix + iy * iy);
    double tx = 0, ty = 0;
    if (mag > _inputDeadzone) {
      final m = math.min(1.0, mag);
      tx = (ix / mag) * m;
      ty = (iy / mag) * m;
    }

    _frame.vx += tx * AdventurePhysics.driftAccel * _driftBoost * dt;
    _frame.vy += ty * AdventurePhysics.driftAccel * _driftBoost * dt;

    final damping = math.exp(-AdventurePhysics.driftDamp * dt);
    _frame.vx *= damping;
    _frame.vy *= damping;

    final speed =
        math.sqrt(_frame.vx * _frame.vx + _frame.vy * _frame.vy);
    final speedCap = AdventurePhysics.maxSpeed * _speedCapMultiplier;
    if (speed > speedCap) {
      final k = speedCap / speed;
      _frame.vx *= k;
      _frame.vy *= k;
    }

    _frame.px += _frame.vx * dt;
    _frame.py += _frame.vy * dt;

    _frame.px = clamp(
      _frame.px,
      _worldMarginX,
      (_world?.width ?? _fallbackWorldWidth) - _worldMarginX,
    );
    _frame.py = clamp(_frame.py, -_worldBoundY, _worldBoundY);
  }

  void _updateCamera(double dt) {
    final tcx = _frame.px + _frame.vx * _cameraLookahead;
    final tcy = _frame.py + _frame.vy * _cameraLookahead;
    final k = math.min(1.0, dt * _cameraCatchup);
    _frame.cam = Offset(
      lerp(_frame.cam.dx, tcx, k),
      lerp(_frame.cam.dy, tcy, k),
    );
  }

  void _updateNearBook(double dt) {
    String? nearest;
    double bestDist = AdventurePhysics.reach;
    for (final b in (_world?.books ?? const <WorldBook>[])) {
      final dx = b.x - _frame.px;
      final dy = b.y - _frame.py;
      final d = math.sqrt(dx * dx + dy * dy);
      final near = d < AdventurePhysics.reach;
      b.hot = near ? 1.0 : 0.0;
      b.glow = lerp(b.glow, near ? 1.0 : 0.0, math.min(1.0, dt * 6));
      if (d < bestDist) {
        bestDist = d;
        nearest = b.id;
      }
    }
    _frame.nearBookId = nearest;
  }

  /// Mirror React: refetch hearts, then navigate only if > 0.
  /// If out, show the modal instead — same rule as AdventureWorld.jsx's
  /// pointerdown handler.
  /// Mirrors React's `setLockedHint({en, ar})` — a 3.2s toast at the
  /// top of the screen, not a SnackBar. Auto-dismisses.
  void _showLockedHint(String en, String ar) {
    _lockedHintTimer?.cancel();
    setState(() {
      _lockedHintEn = en;
      _lockedHintAr = ar;
    });
    _lockedHintTimer = Timer(
      const Duration(milliseconds: 3200),
      () {
        if (mounted) {
          setState(() {
            _lockedHintEn = null;
            _lockedHintAr = null;
          });
        }
      },
    );
  }

  Future<void> _tryEnterGate(String lessonId) async {
    Map<String, dynamic> hearts;
    try {
      hearts = await _api.hearts();
    } catch (_) {
      hearts = const {};
    }
    final live = (hearts['hearts'] as num?)?.toInt() ?? 1;
    if (live <= 0) {
      if (!mounted) return;
      setState(() {
        _heartsRefillMinutes =
            (hearts['hearts_refill_minutes'] as num?)?.toInt() ??
                (hearts['refill_minutes'] as num?)?.toInt() ??
                30;
        _showNoHearts = true;
      });
      return;
    }
    if (!mounted) return;
    await Navigator.pushNamed(
      context,
      '/adventure/gate',
      arguments: {
        'lessonId': lessonId,
        'bookId': _chosenMaterialId,
      },
    );
    if (mounted) await _loadWorld();
  }

  /// Re-read hearts — used by the out-of-hearts modal's Refresh button.
  Future<void> _refreshHearts() async {
    Map<String, dynamic> hearts;
    try {
      hearts = await _api.hearts();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _hearts = (hearts['hearts'] as num?)?.toInt() ?? _hearts;
      _heartsMax = (hearts['hearts_max'] as num?)?.toInt() ??
          (hearts['max'] as num?)?.toInt() ??
          _heartsMax;
      if (_hearts > 0) _showNoHearts = false;
    });
  }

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

  /// Same formula as WorldPainter._gateScreenPos — must stay in sync.
  Offset _gateScreenPos(WorldBook book, int i, Size viewport) {
    final camSX = viewport.width / 2 - _frame.cam.dx;
    final camSY = viewport.height / 2 - _frame.cam.dy;
    return Offset(
      camSX +
          book.x +
          AdventureGateGeom.startX +
          i * AdventureGateGeom.spacingFor(viewport.width),
      camSY + book.y + math.sin(i / AdventureGateGeom.wavePer) * AdventureGateGeom.waveAmp,
    );
  }

  void _onTapUp(TapUpDetails d) {
    final size = MediaQuery.of(context).size;
    final world = _world;
    if (world == null || world.books.isEmpty) return;

    // 1. Gate pin hit-test — matches React's orbitHits flow.
    if (_chosenGates.isNotEmpty) {
      final book = world.books.first;
      final gateR = AdventureGateGeom.radiusFor(size.width);
      final hitR = gateR + AdventureGateGeom.hitPadding;

      for (var i = 0; i < _chosenGates.length; i++) {
        final gate = _chosenGates[i];
        final p = _gateScreenPos(book, i, size);
        if ((d.localPosition - p).distance <= hitR) {
          if (gate.unlocked || gate.passed) {
            _tryEnterGate(gate.lessonId);
          } else {
            // Same three-way branch as React's pointerdown handler.
            final b = gate.blockedBy;
            if (b != null && b['type'] == 'cross_book_wave') {
              final n = b['required_in_other_subject'] ?? 'N';
              _showLockedHint(
                'Pass $n gates in another subject first',
                'اجتز $n بوابات في مادة أخرى أولاً',
              );
            } else if (b != null &&
                b['type'] == 'same_book_previous') {
              final tEn = b['title_en'] ?? 'the previous gate';
              final tAr = b['title_ar'] ?? 'البوابة السابقة';
              _showLockedHint(
                'Pass "$tEn" first',
                'اجتز "$tAr" أولاً',
              );
            } else {
              _showLockedHint(
                'Finish the previous gate first',
                'أكمل البوابة السابقة أولاً',
              );
            }
          }
          return;
        }
      }
    }

    // 2. Fallback — book tap opens the current gate.
    if (_currentGateId != null) {
      _tryEnterGate(_currentGateId!);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _lockedHintTimer?.cancel();
    AdventureAudio.instance.stop();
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
        backgroundColor: Color(0xFFF0DEBE),
        body: OpeningOverlay(),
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
                const Icon(LucideIcons.alertCircle,
                    size: 48, color: Colors.black38),
                const SizedBox(height: 16),
                Text('Could not load adventure world',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: appPal.ink)),
                const SizedBox(height: 8),
                Text(_loadError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: appPal.slate, fontSize: 12)),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _loaded = false;
                      _loadError = null;
                    });
                    _loadWorld();
                  },
                  child: Text(context.t('common.retry')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF8FB8D8),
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
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: WorldPainter(
                      world: _world!,
                      palette: _palette,
                      viewportSize: size,
                      weather: _weather,
                      rider: _rider,
                      frame: _frame,
                      chosenMaterial: _chosenMaterialId,
                      chosenGates: _chosenGates,
                      currentGateId: _currentGateId,
                    ),
                  ),
                ),

                // Top-center: stats HUD
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _HudPanel(
                    palette: _palette,
                    isAr: Localizations.localeOf(context)
                            .languageCode ==
                        'ar',
                    xp: _xp,
                    gems: _gems,
                    steps: _steps,
                    stepsMax: 3,
                    atlasUnlocked: _atlasUnlocked,
                    atlasTotal: _atlasTotal,
                    hearts: _hearts,
                    heartsMax: _heartsMax,
                      onClose: () => Navigator.pop(context),
                    ),
                  ),
                ),

                // Joystick knob overlay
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
                // Out-of-hearts modal — mirrors React's overlay
                if (_showNoHearts)
                  Positioned.fill(
                    child: _NoHeartsModal(
                      isAr: Localizations.localeOf(context).languageCode ==
                          'ar',
                      palette: _palette,
                      minutes: _heartsRefillMinutes,
                      onRefresh: _refreshHearts,
                      onDismiss: () => setState(() => _showNoHearts = false),
                    ),
                  ),

                // Locked-gate hint toast — same timing + look as React
                if (_lockedHintEn != null)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 84,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _LockedHintToast(
                        en: _lockedHintEn!,
                        ar: _lockedHintAr ?? '',
                        palette: _palette,
                      ),
                    ),
                  ),

                // Bottom rail — five medallions, centered
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: MediaQuery.of(context).padding.bottom + 14,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Medallion(
                        glyph: '\u{1F5FA}',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/passport'),
                      ),
                      _Medallion(
                        glyph: '\u{1F4DC}',
                        palette: _palette,
                        badge: _questCount,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/quests'),
                      ),
                      _Medallion(
                        glyph: '\u{1F392}',
                        palette: _palette,
                        badge: _bagCount,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/inventory'),
                      ),
                      _Medallion(
                        glyph: '\u{1F3A8}',
                        palette: _palette,
                        onTap: () => Navigator.pushNamed(
                            context, '/adventure/avatar'),
                      ),
                      _Medallion(
                        glyph: '\u{1F504}',
                        palette: _palette,
                        onTap: _changeBook,
                      ),
                      _Medallion(
                        glyph: AdventureAudio.instance.muted
                            ? '\u{1F507}'
                            : '\u{1F50A}',
                        palette: _palette,
                        onTap: () async {
                          await showSoundPickerSheet(context);
                          if (mounted) setState(() {});
                        },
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

class _MergedGates {
  const _MergedGates({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.color,
    required this.gates,
    required this.currentGateId,
  });
  final String id;
  final String titleEn;
  final String titleAr;
  final String color;
  final List<WorldGate> gates;
  final String? currentGateId;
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


Color? _parseHexColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? null : Color(n);
}

class _Medallion extends StatelessWidget {
  const _Medallion({
    required this.glyph,
    required this.palette,
    required this.onTap,
    this.badge = 0,
  });
  final String glyph;
  final AdventurePalette palette;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final isDark = palette.isDark;
    final glassA = isDark
        ? const Color.fromRGBO(20, 24, 46, 0.72)
        : const Color.fromRGBO(255, 252, 244, 0.74);
    final glassB = isDark
        ? const Color.fromRGBO(10, 12, 28, 0.54)
        : const Color.fromRGBO(250, 238, 214, 0.56);
    final edge = isDark
        ? const Color.fromRGBO(232, 200, 122, 0.30)
        : const Color.fromRGBO(184, 134, 47, 0.42);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.36, -0.48),
                    radius: 1.0,
                    colors: [glassA, glassB],
                  ),
                  border: Border.all(color: edge, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? const Color.fromRGBO(0, 0, 0, 0.36)
                          : const Color.fromRGBO(110, 72, 28, 0.20),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  glyph,
                  style: const TextStyle(fontSize: 20, height: 1.0),
                ),
              ),
            ),
          ),
        ),
        if (badge > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              constraints:
                  const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFD4A843), Color(0xFFB8862F)],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Color(0xF2FFFAF0),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: palette.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HudPanel extends StatelessWidget {
  const _HudPanel({
    required this.palette,
    required this.isAr,
    required this.xp,
    required this.gems,
    required this.steps,
    required this.stepsMax,
    required this.atlasUnlocked,
    required this.atlasTotal,
    required this.hearts,
    required this.heartsMax,
    required this.onClose,
  });

  final AdventurePalette palette;
  final bool isAr;
  final int xp;
  final int gems;
  final int steps;
  final int stepsMax;
  final int atlasUnlocked;
  final int atlasTotal;
  final int hearts;
  final int heartsMax;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final pct = atlasTotal == 0 ? 0.0 : atlasUnlocked / atlasTotal;
    final isDark = palette.isDark;
    final glassColor = isDark
        ? const Color.fromRGBO(9, 11, 26, 0.60)
        : const Color.fromRGBO(255, 251, 243, 0.66);
    final edge = isDark
        ? const Color.fromRGBO(232, 200, 122, 0.24)
        : const Color.fromRGBO(184, 134, 47, 0.34);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: glassColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: edge),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color.fromRGBO(0, 0, 0, 0.45)
                      : const Color.fromRGBO(110, 72, 28, 0.22),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: onClose,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            LucideIcons.x,
                            size: 16,
                            color: palette.gold.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _HudStat(
                        label: context.t('adventure.hearts'),
                        value: '$hearts/$heartsMax',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.atlas'),
                        value: '$atlasUnlocked/$atlasTotal',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.steps'),
                        value: '$steps/$stepsMax',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.gems'),
                        value: '$gems',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.xp'),
                        value: '$xp',
                        palette: palette,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 200,
                    height: 2,
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: const Color.fromRGBO(184, 134, 47, 0.18),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: pct.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color.fromRGBO(232, 200, 122, 0.45),
                                  palette.goldBright,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HudStat extends StatelessWidget {
  const _HudStat({
    required this.label,
    required this.value,
    required this.palette,
  });
  final String label;
  final String value;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              letterSpacing: 0.3,
              color: palette.gold.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.05,
              color: palette.parchment,
            ),
          ),
        ],
      ),
    );
  }
}

class _Rune extends StatelessWidget {
  const _Rune({required this.palette});
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Icon(
        LucideIcons.chevronRight,
        size: 10,
        color: palette.gold.withValues(alpha: 0.4),
      ),
    );
  }
}

class _NoHeartsModal extends StatelessWidget {
  const _NoHeartsModal({
    required this.isAr,
    required this.palette,
    required this.minutes,
    required this.onRefresh,
    required this.onDismiss,
  });

  final bool isAr;
  final AdventurePalette palette;
  final int minutes;
  final Future<void> Function() onRefresh;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xE0080416),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 32),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF514102A), Color(0xFA0A081A)],
          ),
          border: Border.all(color: const Color(0x8CE8C87A)),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0xBF000000),
              blurRadius: 80,
              offset: Offset(0, 30),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('\u{1F494}', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              isAr ? 'لا قلوب متبقية' : 'Out of hearts',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: palette.goldBright,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                'لا يمكنك لعب بوابة جديدة الآن',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: palette.parchment.withValues(alpha: 0.72),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isAr
                  ? 'القلب التالي خلال $minutes دقيقة'
                  : 'Next heart in $minutes minutes',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: palette.parchment.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () async {
                    await onRefresh();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.goldBright),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAr ? 'تحديث' : 'Refresh',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.gold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onDismiss,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD4A843), Color(0xFFC4765A)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAr ? 'حسنًا' : context.t('common.ok'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0A0818),
                      ),
                    ),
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

class _LockedHintToast extends StatelessWidget {
  const _LockedHintToast({
    required this.en,
    required this.ar,
    required this.palette,
  });

  final String en;
  final String ar;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 460, minWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xF014102A),
        border: Border.all(color: const Color(0x8CE8C87A)),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x8C000000),
            blurRadius: 40,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '\u{1F512} $en',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF7E3B0),
              letterSpacing: 0.3,
            ),
          ),
          if (ar.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              ar,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 15,
                color: Color(0xFFF7E3B0),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
