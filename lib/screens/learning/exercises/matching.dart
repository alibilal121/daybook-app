import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/audio/sound_service.dart';
import '../../../models/exercise.dart';
import '../../../theme/app_theme.dart';

class MatchingExercise extends StatefulWidget {
  final Exercise exercise;
  final ValueChanged<String> onComplete;

  const MatchingExercise({
    super.key,
    required this.exercise,
    required this.onComplete,
  });

  @override
  State<MatchingExercise> createState() => _MatchingExerciseState();
}

class _MatchingExerciseState extends State<MatchingExercise> {
  late List<String> _left;
  late List<String> _right;

  /// The correct partner of every left word (kept before the right column is shuffled).
  late Map<String, String> _partner;
  String? _selectedLeft;
  String? _selectedRight;
  final Set<String> _matched = {};
  final Set<String> _matchedRight = {};
  int _mistakes = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final options = widget.exercise.options ?? [];
    final pairs = <String>[];
    // If odd, drop last
    for (var i = 0; i + 1 < options.length; i += 2) {
      pairs.add(options[i]);
      pairs.add(options[i + 1]);
    }

    // Left = first of each pair, Right = second
    final lefts = <String>[];
    final rights = <String>[];
    final partner = <String, String>{};
    for (var i = 0; i + 1 < pairs.length; i += 2) {
      lefts.add(pairs[i]);
      rights.add(pairs[i + 1]);
      partner[pairs[i]] = pairs[i + 1];
    }

    _left = lefts;
    _partner = partner;
    _right = rights..shuffle(Random());
  }

  void _tryMatch() {
    if (_selectedLeft == null || _selectedRight == null || _busy) return;

    // Right column is shuffled, so compare with the real partner, not the position.
    if (_partner[_selectedLeft!] == _selectedRight) {
      sfx('correct');
      setState(() {
        _matched.add(_selectedLeft!);
        _matchedRight.add(_selectedRight!);
        _selectedLeft = null;
        _selectedRight = null;
      });
      if (_matched.length == _left.length) {
        widget.onComplete('complete');
      }
    } else {
      sfx('wrong');
      _busy = true;
      setState(() => _mistakes++);
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${_matched.length} / ${_left.length} matched',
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
                children: _left.map((word) {
                  final isMatched = _matched.contains(word);
                  final isSelected = _selectedLeft == word;
                  return _MatchTile(
                    label: word,
                    selected: isSelected,
                    matched: isMatched,
                    color: AppColors.sky,
                    onTap: (isMatched || _busy)
                        ? null
                        : () {
                            sfx('tap');
                            setState(() => _selectedLeft = word);
                            _tryMatch();
                          },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: _right.map((word) {
                  final isMatched = _matchedRight.contains(word);
                  final isSelected = _selectedRight == word;
                  return _MatchTile(
                    label: word,
                    selected: isSelected,
                    matched: isMatched,
                    color: AppColors.green,
                    onTap: (isMatched || _busy)
                        ? null
                        : () {
                            sfx('tap');
                            setState(() => _selectedRight = word);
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
