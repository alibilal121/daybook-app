import '../../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/audio/sound_service.dart';
import '../../../models/exercise.dart';
import '../../../models/matching_pair.dart';
import '../../../models/matching_support_labels.dart';
import '../../../theme/app_theme.dart';

class MatchingExercise extends StatefulWidget {
  final Exercise exercise;
  final ValueChanged<String> onComplete;
  final ValueChanged<int>? onPronounce;
  final VoidCallback? onWrongPair;

  const MatchingExercise({
    super.key,
    required this.exercise,
    required this.onComplete,
    this.onPronounce,
    this.onWrongPair,
  });

  @override
  State<MatchingExercise> createState() => _MatchingExerciseState();
}

class _MatchingExerciseState extends State<MatchingExercise> {
  late List<MatchingPair> _left;
  late List<MatchingPair> _right;
  int? _selectedLeft;
  int? _selectedRight;
  final Set<int> _matched = {};
  int _generation = 0;
  int _mistakes = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _resetPairs();
  }

  void _resetPairs() {
    _generation++;
    _left = MatchingPair.fromOptions(widget.exercise.options ?? []);
    _right = List<MatchingPair>.of(_left)..shuffle();
    _selectedLeft = null;
    _selectedRight = null;
    _matched.clear();
    _mistakes = 0;
    _busy = false;
  }

  @override
  void didUpdateWidget(covariant MatchingExercise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id ||
        !listEquals(oldWidget.exercise.options, widget.exercise.options)) {
      _resetPairs();
    }
  }

  void _tryMatch() {
    if (_selectedLeft == null || _selectedRight == null || _busy) return;

    if (_selectedLeft == _selectedRight) {
      sfx('correct');
      setState(() {
        _matched.add(_selectedLeft!);
        _selectedLeft = null;
        _selectedRight = null;
      });
      if (_matched.length == _left.length) {
        widget.onComplete('complete');
      }
    } else {
      sfx('wrong');
      widget.onWrongPair?.call();
      _busy = true;
      setState(() => _mistakes++);
      final generation = _generation;
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && generation == _generation) {
          setState(() {
            _selectedLeft = null;
            _selectedRight = null;
            _busy = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = matchingSupportLabels(
      widget.exercise,
      Localizations.localeOf(context).languageCode,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t('ui.matched', {'v0': (_matched.length).toString(), 'v1': (_left.length).toString()}),
          textAlign: TextAlign.center,
          style: AppText.body(AppColors.neutral500),
        ),
        const SizedBox(height: 4),
        if (_mistakes > 0)
          Text(
            '$_mistakes ${_mistakes == 1 ? "mistake" : "mistakes"}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.rose),
          ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: _left.map((pair) {
                  final isMatched = _matched.contains(pair.id);
                  final isSelected = _selectedLeft == pair.id;
                  return _MatchTile(
                    key: ValueKey('match-left-${pair.id}'),
                    label: pair.left,
                    selected: isSelected,
                    matched: isMatched,
                    color: AppColors.sky,
                    onTap: (isMatched || _busy)
                        ? null
                        : () {
                            sfx('tap');
                            setState(() => _selectedLeft = pair.id);
                            widget.onPronounce?.call(pair.id * 2);
                            _tryMatch();
                          },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: _right.map((pair) {
                  final isMatched = _matched.contains(pair.id);
                  final isSelected = _selectedRight == pair.id;
                  return _MatchTile(
                    key: ValueKey('match-right-${pair.id}'),
                    label: labels?[pair.id * 2 + 1] ?? pair.right,
                    selected: isSelected,
                    matched: isMatched,
                    color: AppColors.green,
                    onTap: (isMatched || _busy)
                        ? null
                        : () {
                            sfx('tap');
                            setState(() => _selectedRight = pair.id);
                            _tryMatch();
                          },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MatchTile extends StatelessWidget {
  final String label;
  final bool selected;
  final bool matched;
  final Color color;
  final VoidCallback? onTap;

  const _MatchTile({
    super.key,
    required this.label,
    required this.selected,
    required this.matched,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.white;
    Color border = AppColors.neutral200;

    if (matched) {
      bg = AppColors.green.withValues(alpha: 0.1);
      border = AppColors.green;
    } else if (selected) {
      bg = color.withValues(alpha: 0.1);
      border = color;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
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
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutral700,
                  ),
                ),
              ),
              if (matched)
                const Icon(LucideIcons.checkCircle,
                    color: AppColors.green, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
