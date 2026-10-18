import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/i18n/l10n.dart';

class MatchingExerciseScreen extends StatefulWidget {
  const MatchingExerciseScreen({
    super.key,
    required this.lessonId,
    this.lessonTitle,
    this.pairs,
  });
  final String lessonId;
  final String? lessonTitle;
  final List<Map<String, String>>? pairs;

  @override
  State<MatchingExerciseScreen> createState() => _MatchingExerciseScreenState();
}

class _MatchingExerciseScreenState extends State<MatchingExerciseScreen> {
  final List<Map<String, String>> _defaultPairs = [
    {'left': '你好', 'right': 'Hello'},
    {'left': '谢谢', 'right': 'Thank you'},
    {'left': '再见', 'right': 'Goodbye'},
  ];

  late List<Map<String, String>> _pairs;
  String? _selectedLeft;
  String? _selectedRight;
  final Set<String> _matched = {};
  int _mistakes = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pairs = widget.pairs ?? _defaultPairs;
  }

  void _tryMatch() {
    if (_selectedLeft == null || _selectedRight == null || _busy) return;
    final left = _selectedLeft!;
    final right = _selectedRight!;

    final pair = _pairs.firstWhere(
      (p) => p['left'] == left,
      orElse: () => {},
    );
    final isMatch = pair['right'] == right;

    if (isMatch) {
      setState(() {
        _matched.add(left);
        _selectedLeft = null;
        _selectedRight = null;
      });
      if (_matched.length == _pairs.length) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) Navigator.pop(context);
        });
      }
    } else {
      _busy = true;
      setState(() => _mistakes++);
      Future.delayed(const Duration(milliseconds: 400), () {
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
    final c = DbColors.of(context);
    final rightOptions = _pairs.map((e) => e['right']!).toList()..shuffle();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? DbSpace.x10 : DbSpace.x6,
                vertical: wide ? DbSpace.x8 : DbSpace.x6,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(LucideIcons.x, color: c.text),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: DbRadius.rPill,
                              child: LinearProgressIndicator(
                                value: _pairs.isEmpty
                                    ? 0
                                    : _matched.length / _pairs.length,
                                minHeight: 8,
                                color: c.primary,
                                backgroundColor: c.surfaceAlt,
                              ),
                            ),
                          ),
                          const SizedBox(width: DbSpace.x4),
                          Text(
                            '${_matched.length}/${_pairs.length}',
                            style: DbType.label.copyWith(
                              color: c.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x4),
                      Text(
                        context.t('ui.match_the_pairs').toUpperCase(),
                        style: DbType.label.copyWith(
                          color: c.textMuted,
                          letterSpacing: 0.9,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: DbSpace.x3),
                      Text(
                        context.t('auto.tap_to_match'),
                        style: DbType.titleLg.copyWith(color: c.text),
                      ),
                      const SizedBox(height: DbSpace.x2),
                      Text(
                        _mistakes == 0
                            ? context.t('auto.perfect_so_far')
                            : '$_mistakes ${_mistakes == 1 ? "mistake" : "mistakes"}',
                        style: DbType.body.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: DbSpace.x8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: _pairs.map((pair) {
                                final left = pair['left']!;
                                final isMatched = _matched.contains(left);
                                final isSelected = _selectedLeft == left;
                                return Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: DbSpace.x3),
                                  child: _MatchTile(
                                    label: left,
                                    selected: isSelected,
                                    matched: isMatched,
                                    accent: c.primary,
                                    onTap: (isMatched || _busy)
                                        ? null
                                        : () {
                                            setState(
                                                () => _selectedLeft = left);
                                            _tryMatch();
                                          },
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(width: DbSpace.x4),
                          Expanded(
                            child: Column(
                              children: rightOptions.map((right) {
                                final isMatched = _pairs.any((p) =>
                                    p['right'] == right &&
                                    _matched.contains(p['left']));
                                final isSelected = _selectedRight == right;
                                return Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: DbSpace.x3),
                                  child: _MatchTile(
                                    label: right,
                                    selected: isSelected,
                                    matched: isMatched,
                                    accent: c.accent,
                                    onTap: (isMatched || _busy)
                                        ? null
                                        : () {
                                            setState(
                                                () => _selectedRight = right);
                                            _tryMatch();
                                          },
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x6),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.label,
    required this.selected,
    required this.matched,
    required this.accent,
    this.onTap,
  });
  final String label;
  final bool selected;
  final bool matched;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final bg = matched
        ? c.success.withValues(alpha: 0.12)
        : selected
            ? accent.withValues(alpha: 0.12)
            : c.surface;
    final border = matched
        ? c.success
        : selected
            ? accent
            : c.border;

    return DbCard(
      onTap: onTap,
      color: bg,
      borderColor: border,
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x4, vertical: DbSpace.x4 + 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: DbType.titleLg.copyWith(
                color: c.text,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (matched)
            Icon(LucideIcons.checkCircle, color: c.success, size: 18),
        ],
      ),
    );
  }
}
