import '../../../widgets/db/db.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../school/widgets/renderers/renderer_registry.dart';
import '../services/adventure_api.dart';
import '../widgets/adventure_backdrop.dart';
import '../games/answer_cannon_game.dart';
import '../games/answer_catcher_game.dart';
import '../games/snake_knowledge_game.dart';

/// Native port of `GateChallenge.jsx`.
///
/// Flow: fetch /adventure/gate/:lessonId → intro screen → Play → the
/// matching arcade game (AnswerCatcher / SnakeKnowledge / AnswerCannon)
/// → win/lose → POST /adventure/progress/advance → back to the world.
///
/// The games live in lib/features/school/widgets/renderers/games/ and are
/// dispatched through renderer_registry.buildRenderer.
class GateChallengeScreen extends StatefulWidget {
  const GateChallengeScreen({
    super.key,
    required this.lessonId,
    this.bookId,
  });

  final String lessonId;
  final String? bookId;

  @override
  State<GateChallengeScreen> createState() => _GateChallengeScreenState();
}

class _GateChallengeScreenState extends State<GateChallengeScreen> {
  late final AdventureApi _api;

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _payload;

  /// intro | playing | won | lost
  String _phase = 'intro';

  double _lastScore = 0;
  Map<String, dynamic>? _awarded;
  String? _saveError;
  int _heartsLive = 3;
  int _heartsMax = 5;

  /// Short codes from the server (`catcher`, `snake`, `cannon`) map to the
  /// template codes the renderer registry understands.
  static const _gameTypeAlias = <String, String>{
    'catcher': 'answerCatcher',
    'snake': 'snakeKnowledge',
    'cannon': 'answerCannon',
    'answerCatcher': 'answerCatcher',
    'snakeKnowledge': 'snakeKnowledge',
    'answerCannon': 'answerCannon',
  };

  @override
  void initState() {
    super.initState();
    _api = AdventureApi(context.read<ApiClient>());
    _loadGate();
  }

  Future<void> _loadGate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _api.getGate(widget.lessonId);
      Map<String, dynamic> heartsRes = const {};
      try {
        heartsRes = await _api.hearts();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _payload = p;
        _phase = 'intro';
        _loading = false;
        _heartsLive = (heartsRes['hearts'] as num?)?.toInt() ?? 3;
        _heartsMax = (heartsRes['hearts_max'] as num?)?.toInt() ??
            (heartsRes['max'] as num?)?.toInt() ??
            5;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _start() {
    setState(() {
      _phase = 'playing';
      _lastScore = 0;
      _awarded = null;
      _saveError = null;
    });
  }

  Future<void> _onAnswer({
    required bool isCorrect,
    required double score,
    required Map<String, dynamic> answerJson,
    int? distractorIndex,
  }) async {
    final finalScore = score.clamp(0.0, 1.0);
    setState(() {
      _lastScore = finalScore;
      if (!isCorrect) {
        _phase = 'lost';
      } else {
        _phase = 'won';
        _saveError = null;
      }
    });

    if (!isCorrect) return;

    try {
      final r = await _api.advance(widget.lessonId, finalScore);
      if (!mounted) return;
      setState(() => _awarded = (r['gate'] as Map?)?.cast<String, dynamic>());
    } catch (e) {
      if (!mounted) return;
      setState(() => _saveError = e.toString());
    }
  }

  void _back() {
    Navigator.of(context).maybePop();
  }

  void _readLesson() {
    Navigator.pushNamed(
      context,
      '/school/lessons/${widget.lessonId}',
      arguments: {'gate': 1, if (widget.bookId != null) 'book': widget.bookId},
    );
  }

  String _gameTemplateCode() {
    final raw = (_payload?['gameType'] ?? '').toString();
    return _gameTypeAlias[raw] ?? raw;
  }

  Map<String, dynamic> _gamePayload() {
    final p = _payload ?? const <String, dynamic>{};
    return <String, dynamic>{
      'mode': 'adventure',
      'correctToWin': p['correctToWin'],
      'statements': p['statements'],
      'questions': p['questions'],
    };
  }

  @override
  Widget build(BuildContext context) {
    final isAr =
        context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AdventureBackdrop(),
          SafeArea(
            child: _loading
                ? const DbLessonShimmer(showHeader: false)
                : _error != null
                    ? _buildError(isAr, isDark)
                    : _buildBody(isAr, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildError(bool isAr, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.circleAlert,
                size: 48,
                color: isDark ? Colors.white38 : Colors.black38),
            const SizedBox(height: 16),
            Text(
              _error ?? (isAr ? 'لم يتم العثور على البوابة' : context.t('auto.gate_not_found')),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            _PrimaryButton(
              label: isAr ? 'رجوع إلى الخريطة' : context.t('auto.back_to_map'),
              onTap: _back,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(bool isAr, bool isDark) {
    if (_phase == 'playing') {
      final code = _gameTemplateCode();
      if (code.isEmpty) {
        return _buildError(isAr, isDark);
      }
      return Column(
        children: [
          Expanded(
            child: _buildGame(code, isAr),
          ),
        ],
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: _phase == 'intro'
              ? _buildIntro(isAr, isDark)
              : _phase == 'won'
                  ? _buildWon(isAr, isDark)
                  : _buildLost(isAr, isDark),
        ),
      ),
    );
  }

  Future<void> _onLoseHeart() async {
    final fresh = await _api.loseHeart();
    if (!mounted) return;
    if (fresh != null) {
      setState(() => _heartsLive = fresh);
    } else {
      setState(() => _heartsLive = (_heartsLive - 1).clamp(0, _heartsMax));
    }
  }

  Widget _buildGame(String code, bool isAr) {
    final payload = _gamePayload();
    switch (code) {
      case 'answerCannon':
        return AnswerCannonGame(
          payload: payload,
          rtl: isAr,
          onAnswer: _onAnswer,
        );
      case 'answerCatcher':
        return AnswerCatcherGame(
          payload: payload,
          rtl: isAr,
          onAnswer: _onAnswer,
          initialHearts: _heartsLive,
          initialHeartsMax: _heartsMax,
          onLoseHeart: _onLoseHeart,
        );
      case 'snakeKnowledge':
        return SnakeKnowledgeGame(
          payload: payload,
          rtl: isAr,
          onAnswer: _onAnswer,
          initialHearts: _heartsLive,
          initialHeartsMax: _heartsMax,
          onLoseHeart: _onLoseHeart,
        );
      default:
        return buildRenderer(
          templateCode: code,
          payload: payload,
          lang: isAr ? 'ar' : 'en',
          onAnswer: _onAnswer,
          locked: false,
        );
    }
  }

  Widget _buildIntro(bool isAr, bool isDark) {
    final title = (_payload?['title'] ?? '').toString();
    return _Panel(
      isDark: isDark,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFB8862F),
              height: 1.3,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            isAr
                ? 'اجمع 4 إجابات صحيحة لاجتياز البوابة، أو اقرأ الدرس أولاً.'
                : context.t('auto.collect_4_correct_answers_to_pass_the_gate_or_read_the_lesso'),
            textAlign: TextAlign.center,
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
              fontSize: 14,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 34),
          _PrimaryButton(
            label: isAr ? 'ابدأ التحدي' : context.t('nav.play'),
            onTap: _start,
            fullWidth: true,
          ),
          const SizedBox(height: 10),
          _SecondaryButton(
            label: isAr ? 'اقرأ الدرس' : context.t('auto.read_lesson'),
            onTap: _readLesson,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildWon(bool isAr, bool isDark) {
    final xp = (_awarded?['xp_awarded'] as num?)?.toInt() ?? 0;
    final replay = _awarded?['replay'] == true;
    return _Panel(
      isDark: isDark,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '',
            style: TextStyle(height: 0),
          ),
          Text(
            isAr ? 'أحسنت! فتحت البوابة' : context.t('auto.well_done_gate_unlocked'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4E9C89),
            ),
          ),
          const SizedBox(height: 10),
          _ScoreChip(
            text: '${(_lastScore * 100).round()}%',
            color: const Color(0xFF4E9C89),
          ),
          if (xp > 0) ...[
            const SizedBox(height: 16),
            Text(
              context.t('ui.xp_3b4171', {'v0': (xp).toString(), 'v1': (replay ? (isAr ? ' (إعادة)' : ' (replay)') : '').toString()}),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB8862F),
              ),
            ),
          ],
          if (_saveError != null) ...[
            const SizedBox(height: 16),
            Text(
              isAr
                  ? 'تعذّر حفظ تقدمك — حاول مرة أخرى قبل المغادرة.'
                  : context.t('auto.your_progress_could_not_be_saved_try_again_before_leaving'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFC4534A), fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 24),
          _PrimaryButton(
            label: isAr ? 'العودة إلى الخريطة' : context.t('common.continue'),
            onTap: _back,
          ),
        ],
      ),
    );
  }

  Widget _buildLost(bool isAr, bool isDark) {
    return _Panel(
      isDark: isDark,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isAr ? 'لم تكتمل البوابة' : context.t('auto.gate_not_completed'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFC4534A),
            ),
          ),
          const SizedBox(height: 10),
          _ScoreChip(
            text: '${(_lastScore * 100).round()}%',
            color: const Color(0xFFC4534A),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: _PrimaryButton(
                  label: isAr ? 'حاول مجددًا' : context.t('common.retry'),
                  onTap: _start,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: _SecondaryButton(
                  label: isAr ? 'اقرأ الدرس' : context.t('auto.read_lesson'),
                  onTap: _readLesson,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Shared widgets
// ═════════════════════════════════════════════════════════════════

class _Panel extends StatelessWidget {
  const _Panel({required this.isDark, required this.child});
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fill = isDark
        ? const Color(0x8C0A0818)   // 55% navy glass
        : const Color(0x73FBF3DE);  // 45% cream glass
    final edge = isDark
        ? const Color(0x59E8C87A)
        : const Color(0x59B8862F);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(38, 44, 38, 38),
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: edge, width: 1),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E6E481C),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD4A843), Color(0xFFC4765A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x51E8A05C),
                  blurRadius: 36,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF0A0818),
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(
                color: const Color(0xFFB8862F),
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFB8862F),
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
