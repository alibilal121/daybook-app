import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/daybook_theme.dart';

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

  @override
  void initState() {
    super.initState();
    _pairs = widget.pairs ?? _defaultPairs;
  }

  void _tryMatch() {
    if (_selectedLeft == null || _selectedRight == null) return;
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
      setState(() => _mistakes++);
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

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);
    final rightOptions = _pairs.map((e) => e['right']!).toList()..shuffle();

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 40 : 24,
                vertical: wide ? 32 : 24,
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
                            icon: Icon(LucideIcons.x, color: p.ink),
                            splashRadius: 22,
                          ),
                          Expanded(
                            child: DaybookProgressBar(
                              value: _pairs.isEmpty
                                  ? 0
                                  : _matched.length / _pairs.length,
                              color: DaybookTracks.learn,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '${_matched.length}/${_pairs.length}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.slate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('MATCH THE PAIRS',
                          style: DaybookText.dateLine(p.slate)),
                      const SizedBox(height: 10),
                      Text('Tap to match.',
                          style: DaybookText.sectionTitle(p.ink)),
                      const SizedBox(height: 6),
                      Text(
                        _mistakes == 0
                            ? 'Perfect so far'
                            : '$_mistakes ${_mistakes == 1 ? "mistake" : "mistakes"}',
                        style: DaybookText.body(p.slate),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left column
                          Expanded(
                            child: Column(
                              children: _pairs.map((pair) {
                                final left = pair['left']!;
                                final isMatched = _matched.contains(left);
                                final isSelected = _selectedLeft == left;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _MatchTile(
                                    label: left,
                                    selected: isSelected,
                                    matched: isMatched,
                                    accent: DaybookTracks.learn,
                                    palette: p,
                                    onTap: isMatched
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
                          const SizedBox(width: 14),
                          // Right column
                          Expanded(
                            child: Column(
                              children: rightOptions.map((right) {
                                final isMatched = _pairs.any((p) =>
                                    p['right'] == right &&
                                    _matched.contains(p['left']));
                                final isSelected = _selectedRight == right;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _MatchTile(
                                    label: right,
                                    selected: isSelected,
                                    matched: isMatched,
                                    accent: p.pine,
                                    palette: p,
                                    onTap: isMatched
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
                      const SizedBox(height: 24),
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
    required this.palette,
    this.onTap,
  });
  final String label;
  final bool selected;
  final bool matched;
  final Color accent;
  final DaybookPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = matched
        ? palette.pine.withValues(alpha: 0.1)
        : selected
            ? accent.withValues(alpha: 0.1)
            : palette.surface;
    final border = matched
        ? palette.pine
        : selected
            ? accent
            : palette.line;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: border, width: selected || matched ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
              if (matched)
                Icon(LucideIcons.checkCircle, color: palette.pine, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
