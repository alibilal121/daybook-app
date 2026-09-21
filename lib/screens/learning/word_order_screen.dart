import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/daybook_theme.dart';

class WordOrderScreen extends StatefulWidget {
  const WordOrderScreen({
    super.key,
    required this.lessonId,
    this.lessonTitle,
    this.correctSentence = 'Hello how are you today',
  });
  final String lessonId;
  final String? lessonTitle;
  final String correctSentence;

  @override
  State<WordOrderScreen> createState() => _WordOrderScreenState();
}

class _WordOrderScreenState extends State<WordOrderScreen> {
  late List<String> _pool;
  final List<String> _chosen = [];
  bool? _correct;

  @override
  void initState() {
    super.initState();
    _pool = widget.correctSentence.split(' ')..shuffle();
  }

  String get _currentAnswer => _chosen.join(' ');

  void _check() {
    setState(() {
      _correct = _currentAnswer.trim() == widget.correctSentence.trim();
    });
    if (_correct == true) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  void _reset() {
    setState(() {
      _chosen.clear();
      _pool = widget.correctSentence.split(' ')..shuffle();
      _correct = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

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
                              value: _chosen.isEmpty
                                  ? 0
                                  : _chosen.length /
                                      widget.correctSentence.split(' ').length,
                              color: DaybookTracks.learn,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('WORD ORDER', style: DaybookText.dateLine(p.slate)),
                      const SizedBox(height: 10),
                      Text('Arrange the sentence.',
                          style: DaybookText.sectionTitle(p.ink)),
                      const SizedBox(height: 6),
                      Text(
                        'Tap the words in the correct order.',
                        style: DaybookText.body(p.slate),
                      ),

                      const SizedBox(height: 32),

                      // Answer area
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 110),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _correct == null
                                ? p.line
                                : _correct == true
                                    ? p.pine
                                    : p.danger,
                            width: _correct == null ? 1 : 1.6,
                          ),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _chosen.isEmpty
                              ? [
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(
                                      'Tap words below to build the sentence',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: p.slate,
                                      ),
                                    ),
                                  ),
                                ]
                              : _chosen.map((w) {
                                  return GestureDetector(
                                    onTap: _correct != null
                                        ? null
                                        : () {
                                            setState(() {
                                              _chosen.remove(w);
                                              _pool.add(w);
                                            });
                                          },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: DaybookTracks.learn
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        w,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: p.ink,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                        ),
                      ),

                      const SizedBox(height: 24),

                      Text('WORDS', style: DaybookText.dateLine(p.slate)),
                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _pool.map((w) {
                          return GestureDetector(
                            onTap: _correct != null
                                ? null
                                : () {
                                    setState(() {
                                      _pool.remove(w);
                                      _chosen.add(w);
                                    });
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.line),
                              ),
                              child: Text(
                                w,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 32),

                      if (_correct == null)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _reset,
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  side: BorderSide(color: p.line),
                                  foregroundColor: p.ink,
                                ),
                                child: const Text('Reset',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: DaybookPrimaryButton(
                                label: 'Check',
                                onPressed: _pool.isEmpty ? _check : null,
                                color: DaybookTracks.learn,
                              ),
                            ),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _correct == true
                                ? p.pine.withValues(alpha: 0.1)
                                : p.danger.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _correct == true
                                ? '✓ Correct!'
                                : '✗ Correct: ${widget.correctSentence}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _correct == true ? p.pine : p.danger,
                            ),
                          ),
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
