import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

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
    final c = DbColors.of(context);
    final total = widget.correctSentence.split(' ').length;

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
                                value: _chosen.isEmpty
                                    ? 0
                                    : _chosen.length / total,
                                minHeight: 8,
                                color: c.primary,
                                backgroundColor: c.surfaceAlt,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x4),
                      Text(
                        context.t('admin.studio.exTypeWordOrder').toUpperCase(),
                        style: DbType.label.copyWith(
                          color: c.textMuted,
                          letterSpacing: 0.9,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: DbSpace.x3),
                      Text(
                        context.t('auto.arrange_the_sentence'),
                        style: DbType.titleLg.copyWith(color: c.text),
                      ),
                      const SizedBox(height: DbSpace.x2),
                      Text(
                        context.t('auto.tap_the_words_in_the_correct_order'),
                        style: DbType.body.copyWith(color: c.textMuted),
                      ),
                      const SizedBox(height: DbSpace.x8),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 110),
                        padding: const EdgeInsets.all(DbSpace.x4),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: DbRadius.rXl,
                          border: Border.all(
                            color: _correct == null
                                ? c.border
                                : _correct == true
                                    ? c.success
                                    : c.danger,
                            width: _correct == null ? 1 : 1.6,
                          ),
                        ),
                        child: Wrap(
                          spacing: DbSpace.x2,
                          runSpacing: DbSpace.x2,
                          children: _chosen.isEmpty
                              ? [
                                  Padding(
                                    padding: const EdgeInsets.all(DbSpace.x3),
                                    child: Text(
                                      context.t('auto.tap_words_below_to_build_the_sentence'),
                                      style: DbType.caption.copyWith(
                                          color: c.textMuted),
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
                                          horizontal: DbSpace.x4,
                                          vertical: DbSpace.x2),
                                      decoration: BoxDecoration(
                                        color: c.primarySubtle,
                                        borderRadius: DbRadius.rMd,
                                      ),
                                      child: Text(
                                        w,
                                        style: DbType.titleLg.copyWith(
                                          color: c.text,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                        ),
                      ),
                      const SizedBox(height: DbSpace.x6),
                      Text(
                        context.t('game.words').toUpperCase(),
                        style: DbType.label.copyWith(
                          color: c.textMuted,
                          letterSpacing: 0.9,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: DbSpace.x3),
                      Wrap(
                        spacing: DbSpace.x2,
                        runSpacing: DbSpace.x2,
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
                                  horizontal: DbSpace.x4,
                                  vertical: DbSpace.x3),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: DbRadius.rMd,
                                border: Border.all(color: c.border),
                              ),
                              child: Text(
                                w,
                                style: DbType.titleLg.copyWith(
                                  color: c.text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: DbSpace.x8),
                      if (_correct == null)
                        Row(
                          children: [
                            Expanded(
                              child: DbButton(
                                label: context.t('auto.reset'),
                                variant: DbButtonVariant.secondary,
                                expand: true,
                                onPressed: _reset,
                              ),
                            ),
                            const SizedBox(width: DbSpace.x3),
                            Expanded(
                              flex: 2,
                              child: DbButton(
                                label: context.t('lesson.check'),
                                expand: true,
                                onPressed: _pool.isEmpty ? _check : null,
                              ),
                            ),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(DbSpace.x4),
                          decoration: BoxDecoration(
                            color: _correct == true
                                ? c.success.withValues(alpha: 0.1)
                                : c.danger.withValues(alpha: 0.1),
                            borderRadius: DbRadius.rLg,
                          ),
                          child: Text(
                            _correct == true
                                ? context.t('auto.correct')
                                : context.t('ui.correct_687811', {'v0': (widget.correctSentence).toString()}),
                            style: DbType.titleLg.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _correct == true ? c.success : c.danger,
                            ),
                          ),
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
