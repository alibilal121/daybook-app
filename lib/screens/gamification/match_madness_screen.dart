import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api/api_client.dart';
import '../../core/audio/sound_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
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
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _buildBody(p),
      ),
    );
  }

  Widget _buildBody(AppPalette p) {
    if (_state == 'loading') {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.amber),
      );
    }

    if (_state == 'empty' || _state == 'error') {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📚', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              _state == 'empty'
                  ? 'No vocabulary to match yet.'
                  : 'Something went wrong.',
              style: AppText.body(p.slate),
            ),
            const SizedBox(height: 24),
            DuoButton(
              label: 'Go back',
              onPressed: () => Navigator.pop(context),
              variant: DuoButtonVariant.primary,
              size: DuoButtonSize.lg,
            ),
          ],
        ),
      );
    }

    if (_state == 'finished') return _buildFinished(p);

    return _buildPlaying(p);
  }

  Widget _buildPlaying(AppPalette p) {
    final sec = (_elapsedMs / 1000).toStringAsFixed(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: p.ink),
                    splashRadius: 22,
                  ),
                  const Spacer(),
                  _Stat(label: 'TIME', value: '${sec}s', color: AppColors.sky),
                  const SizedBox(width: 16),
                  _Stat(
                      label: 'SCORE', value: '$_score', color: AppColors.amber),
                  const SizedBox(width: 16),
                  if (_combo >= 2)
                    _Stat(
                      label: 'COMBO',
                      value: 'x$_combo',
                      color: AppColors.rose,
                    ),
                ],
              ),
            ),

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Text('MATCH MADNESS', style: AppText.dateLine(p.slate)),
                  const Spacer(),
                  Text(
                    '$_matched / ${_pairs.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: p.slate,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: _pairs.isEmpty ? 0 : _matched / _pairs.length,
                  minHeight: 8,
                  backgroundColor: AppColors.neutral200,
                  valueColor: const AlwaysStoppedAnimation(AppColors.amber),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Grid
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 40 : 16,
                  vertical: 8,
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
                                      color: AppColors.sky,
                                      onTap: () => _selectLeft(t),
                                    ))
                                .toList(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: _rightTiles
                                .map((t) => _TileWidget(
                                      tile: t,
                                      selected: _selectedRight == t,
                                      color: AppColors.green,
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

  Widget _buildFinished(AppPalette p) {
    final sec = (_elapsedMs / 1000).toStringAsFixed(1);
    final accuracy = _pairs.isEmpty
        ? 0
        : ((_pairs.length / (_pairs.length + _mistakes)) * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              const SizedBox(height: 20),
              const Text('🎉', style: TextStyle(fontSize: 80)),
              const SizedBox(height: 16),
              Text(
                'All matched!',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _FinishStat(
                      label: 'SCORE',
                      value: '$_score',
                      color: AppColors.amber,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FinishStat(
                      label: 'TIME',
                      value: '${sec}s',
                      color: AppColors.sky,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _FinishStat(
                      label: 'BEST COMBO',
                      value: 'x$_bestCombo',
                      color: AppColors.rose,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FinishStat(
                      label: 'ACCURACY',
                      value: '$accuracy%',
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              DuoButton(
                label: 'Play again',
                onPressed: _restart,
                variant: DuoButtonVariant.secondary,
                size: DuoButtonSize.lg,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              DuoButton(
                label: 'Back',
                onPressed: () => Navigator.pop(context),
                variant: DuoButtonVariant.default_,
                size: DuoButtonSize.lg,
                fullWidth: true,
              ),
            ],
          ),
        ),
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
    Color bg = Colors.white;
    Color border = AppColors.neutral200;

    if (tile.matched) {
      bg = AppColors.green.withValues(alpha: 0.15);
      border = AppColors.green;
    } else if (selected) {
      bg = color.withValues(alpha: 0.12);
      border = color;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: tile.matched ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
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
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tile.matched
                        ? AppColors.greenDark
                        : AppColors.neutral700,
                  ),
                ),
              ),
              if (tile.matched)
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.green, size: 18),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: AppColors.neutral500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }
}
