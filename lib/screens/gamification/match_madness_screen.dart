import '../../widgets/brand/erydu_icons.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/audio/sound_service.dart';
import '../../core/i18n/l10n.dart';
import 'package:daybook_app/widgets/db/db.dart';

class MatchMadnessScreen extends StatefulWidget {
  const MatchMadnessScreen({super.key});

  @override
  State<MatchMadnessScreen> createState() => _MatchMadnessScreenState();
}

class _MatchMadnessScreenState extends State<MatchMadnessScreen> {
  // States: loading, playing, finished
  String _state = 'loading';

  List<_Pair> _pairs = [];
  List<_Tile> _leftTiles = [];
  List<_Tile> _rightTiles = [];

  _Tile? _selectedLeft;
  _Tile? _selectedRight;
  int _matched = 0;
  int _score = 0;
  int _mistakes = 0;
  int _combo = 0;
  int _bestCombo = 0;

  late DateTime _startedAt;
  int _elapsedMs = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get('/learning/match-madness/pairs');
      final pairsJson = (res.data['pairs'] as List?) ?? [];

      final pairs = pairsJson
          .map((j) => _Pair(
                id: j['id'].toString(),
                word: j['word'].toString(),
                translation: j['translation'].toString(),
              ))
          .toList();

      if (pairs.isEmpty) {
        setState(() => _state = 'empty');
        return;
      }

      // Build tiles
      final left = pairs
          .map((p) => _Tile(id: p.id, label: p.word, pairId: p.id))
          .toList();
      final right = pairs
          .map((p) => _Tile(id: p.id, label: p.translation, pairId: p.id))
          .toList();

      left.shuffle(Random());
      right.shuffle(Random());

      setState(() {
        _pairs = pairs;
        _leftTiles = left;
        _rightTiles = right;
        _state = 'playing';
        _startedAt = DateTime.now();
      });

      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) {
          setState(() => _elapsedMs =
              DateTime.now().difference(_startedAt).inMilliseconds);
        }
      });
    } catch (e) {
      debugPrint('load pairs: $e');
      if (mounted) setState(() => _state = 'error');
    }
  }

  void _selectLeft(_Tile t) {
    if (t.matched) return;
    sfx('tap');
    setState(() => _selectedLeft = t);
    _tryMatch();
  }

  void _selectRight(_Tile t) {
    if (t.matched) return;
    sfx('tap');
    setState(() => _selectedRight = t);
    _tryMatch();
  }

  void _tryMatch() {
    final l = _selectedLeft;
    final r = _selectedRight;
    if (l == null || r == null) return;

    if (l.pairId == r.pairId) {
      sfx('correct');
      _combo++;
      if (_combo > _bestCombo) _bestCombo = _combo;
      final points = 10 + (_combo * 2);
      setState(() {
        l.matched = true;
        r.matched = true;
        _matched++;
        _score += points;
        _selectedLeft = null;
        _selectedRight = null;
      });
      if (_matched == _pairs.length) {
        _finishGame();
      }
    } else {
      sfx('wrong');
      setState(() {
        _mistakes++;
        _combo = 0;
      });
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          setState(() {
            _selectedLeft = null;
            _selectedRight = null;
          });
        }
      });
    }
  }

  Future<void> _finishGame() async {
    _timer?.cancel();
    sfx('finish');
    setState(() => _state = 'finished');

    // Submit score
    try {
      final api = context.read<ApiClient>();
      await api.post('/learning/match-madness/score', data: {
        'score': _score,
        'pairsMatched': _matched,
        'durationMs': _elapsedMs,
      });
    } catch (e) {
      debugPrint('submit score: $e');
    }
  }

  Future<void> _restart() async {
    setState(() {
      _state = 'loading';
      _pairs = [];
      _leftTiles = [];
      _rightTiles = [];
      _matched = 0;
      _score = 0;
      _mistakes = 0;
      _combo = 0;
      _bestCombo = 0;
      _elapsedMs = 0;
      _selectedLeft = null;
      _selectedRight = null;
    });
    _timer?.cancel();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: _buildBody(c),
      ),
    );
  }

  Widget _buildBody(DbColors c) {
    if (_state == 'loading') {
      return const _MatchMadnessSkeleton();
    }

    if (_state == 'empty' || _state == 'error') {
      return DbEmptyState(
        icon: LucideIcons.bookOpenText,
        title: _state == 'empty'
            ? context.t('auto.no_vocabulary_to_match_yet')
            : context.t('auto.something_went_wrong'),
        actionLabel: context.t('auto.go_back'),
        onAction: () => Navigator.pop(context),
      );
    }

    if (_state == 'finished') return _buildFinished(c);

    return _buildPlaying(c);
  }

  Widget _buildPlaying(DbColors c) {
    final sec = (_elapsedMs / 1000).toStringAsFixed(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(LucideIcons.x, color: c.text),
                    splashRadius: 22,
                  ),
                  const Spacer(),
                  _Stat(
                      label: context.t('game.time').toUpperCase(),
                      value: '${sec}s',
                      color: c.info),
                  const SizedBox(width: DbSpace.x4),
                  _Stat(
                      label: context.t('game.score').toUpperCase(),
                      value: '$_score',
                      color: c.warning),
                  const SizedBox(width: DbSpace.x4),
                  if (_combo >= 2)
                    _Stat(
                        label: context.t('game.combo').toUpperCase(),
                        value: 'x$_combo',
                        color: c.danger),
                ],
              ),
            ),

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
              child: Row(
                children: [
                  Text(context.t('practice.matchMadness').toUpperCase(),
                      style: DbType.label.copyWith(color: c.textMuted)),
                  const Spacer(),
                  Text(
                    '$_matched / ${_pairs.length}',
                    style: DbType.caption.copyWith(
                        color: c.textMuted, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DbSpace.x2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
              child: ClipRRect(
                borderRadius: DbRadius.rSm,
                child: LinearProgressIndicator(
                  value: _pairs.isEmpty ? 0 : _matched / _pairs.length,
                  minHeight: 8,
                  backgroundColor: c.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation(c.warning),
                ),
              ),
            ),

            const SizedBox(height: DbSpace.x5),

            // Grid
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? DbSpace.x10 : DbSpace.x4,
                  vertical: DbSpace.x2,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: _leftTiles
                                .map((t) => _TileWidget(
                                      tile: t,
                                      selected: _selectedLeft == t,
                                      color: c.info,
                                      onTap: () => _selectLeft(t),
                                    ))
                                .toList(),
                          ),
                        ),
                        const SizedBox(width: DbSpace.x3),
                        Expanded(
                          child: Column(
                            children: _rightTiles
                                .map((t) => _TileWidget(
                                      tile: t,
                                      selected: _selectedRight == t,
                                      color: c.primary,
                                      onTap: () => _selectRight(t),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFinished(DbColors c) {
    final sec = (_elapsedMs / 1000).toStringAsFixed(1);
    final accuracy = _pairs.isEmpty
        ? 0
        : ((_pairs.length / (_pairs.length + _mistakes)) * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DbSpace.x6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              const SizedBox(height: DbSpace.x5),
              const Text('🎉', style: TextStyle(fontSize: 80)),
              const SizedBox(height: DbSpace.x4),
              Text(context.t('auto.all_matched'),
                  style: DbType.display.copyWith(color: c.text, fontSize: 32)),
              const SizedBox(height: DbSpace.x8),
              Row(
                children: [
                  Expanded(
                      child: _FinishStat(
                          label: context.t('game.score').toUpperCase(),
                          value: '$_score',
                          color: c.warning)),
                  const SizedBox(width: DbSpace.x3),
                  Expanded(
                      child: _FinishStat(
                          label: context.t('game.time').toUpperCase(),
                          value: '${sec}s',
                          color: c.info)),
                ],
              ),
              const SizedBox(height: DbSpace.x3),
              Row(
                children: [
                  Expanded(
                      child: _FinishStat(
                          label: context.t('ui.best_combo').toUpperCase(),
                          value: 'x$_bestCombo',
                          color: c.danger)),
                  const SizedBox(width: DbSpace.x3),
                  Expanded(
                      child: _FinishStat(
                          label: context.t('lesson.accuracy').toUpperCase(),
                          value: '$accuracy%',
                          color: c.success)),
                ],
              ),
              const SizedBox(height: DbSpace.x10),
              DbButton(
                label: context.t('game.playAgain'),
                onPressed: _restart,
                variant: DbButtonVariant.secondary,
                size: DbButtonSize.lg,
                expand: true,
              ),
              const SizedBox(height: DbSpace.x2 + 2),
              DbButton(
                label: context.t('common.back'),
                onPressed: () => Navigator.pop(context),
                variant: DbButtonVariant.ghost,
                size: DbButtonSize.lg,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchMadnessSkeleton extends StatelessWidget {
  const _MatchMadnessSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget column() => Expanded(
          child: DbShimmer(
            child: Column(
              children: List.generate(
                5,
                (_) => Padding(
                  padding: const EdgeInsets.only(bottom: DbSpace.x2 + 2),
                  child: DbSkeletonBox(height: 56, radius: DbRadius.lg),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        children: [
          const SizedBox(height: DbSpace.x6),
          Row(children: [
            column(),
            const SizedBox(width: DbSpace.x3),
            column()
          ]),
        ],
      ),
    );
  }
}

class _Pair {
  final String id;
  final String word;
  final String translation;
  _Pair({required this.id, required this.word, required this.translation});
}

class _Tile {
  final String id;
  final String label;
  final String pairId;
  bool matched = false;
  _Tile({required this.id, required this.label, required this.pairId});
}

class _TileWidget extends StatelessWidget {
  final _Tile tile;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TileWidget({
    required this.tile,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Color bg = c.surface;
    Color border = c.border;

    if (tile.matched) {
      bg = c.success.withValues(alpha: 0.15);
      border = c.success;
    } else if (selected) {
      bg = color.withValues(alpha: 0.12);
      border = color;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x2 + 2),
      child: GestureDetector(
        onTap: tile.matched ? null : onTap,
        child: AnimatedContainer(
          duration: DbMotion.fast,
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x3 + 2, vertical: DbSpace.x4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: DbRadius.rLg,
            border: Border(
              top: BorderSide(color: border, width: 2),
              left: BorderSide(color: border, width: 2),
              right: BorderSide(color: border, width: 2),
              bottom: BorderSide(color: border, width: 4),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tile.label,
                  style: DbType.title.copyWith(
                    color: tile.matched ? c.success : c.text,
                  ),
                ),
              ),
              if (tile.matched)
                const EryduArt('check', size: 23, fallback: '✅'),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label,
            style: DbType.label.copyWith(color: c.textFaint, fontSize: 9)),
        Text(value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

class _FinishStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _FinishStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: DbSpace.x5, horizontal: DbSpace.x3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: DbRadius.rXl,
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: color)),
          const SizedBox(height: DbSpace.x1),
          Text(label, style: DbType.label.copyWith(color: c.textFaint)),
        ],
      ),
    );
  }
}
