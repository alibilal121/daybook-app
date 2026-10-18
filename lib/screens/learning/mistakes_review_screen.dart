import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/audio/sound_service.dart';
import '../../models/practice.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/db/db.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/i18n/l10n.dart';

class MistakesReviewScreen extends StatefulWidget {
  const MistakesReviewScreen({super.key});

  @override
  State<MistakesReviewScreen> createState() => _MistakesReviewScreenState();
}

class _MistakesReviewScreenState extends State<MistakesReviewScreen> {
  int _index = 0;
  String? _selected;
  bool? _lastCorrect;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadMistakes(force: true);
    });
  }

  Future<void> _check(List<MistakeItem> mistakes) async {
    if (_selected == null || _checking) return;
    _checking = true;
    final m = mistakes[_index];
    final correct = _selected == m.correctAnswer;

    setState(() => _lastCorrect = correct);

    if (correct) {
      sfx('correct');
      await context.read<PracticeProvider>().markMistakeCorrect(m.id);
    } else {
      sfx('wrong');
    }

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    if (_index < mistakes.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _lastCorrect = null;
        _checking = false;
      });
    } else {
      // Done — go back
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final mistakes = pp.mistakes;

            if (pp.loadingMistakes && mistakes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(DbSpace.x4),
                child: DbListSkeleton(rows: 4, showAvatar: false),
              );
            }

            if (mistakes.isEmpty) {
              final failed = pp.mistakesFailed;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Row(
                      children: [
                        _backButton(c, () => Navigator.pop(context)),
                        const SizedBox(width: 8),
                        Text(context.t('page.review').toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: failed
                        ? DbEmptyState(
                            icon: LucideIcons.wifiOff,
                            title: context.t('auto.couldnt_load_mistakes'),
                            body: context.t('auto.check_your_connection_and_try_again'),
                            actionLabel: context.t('common.retry'),
                            onAction: () => context
                                .read<PracticeProvider>()
                                .loadMistakes(force: true),
                          )
                        : DbEmptyState(
                            icon: LucideIcons.sparkles,
                            title: context.t('auto.no_mistakes_yet'),
                            body: context.t('auto.keep_learning_anything_you_get_wrong_will_appear_here'),
                          ),
                  ),
                ],
              );
            }

            final m = mistakes[_index];
            final progress = (_index + 1) / mistakes.length;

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
                            icon: Icon(LucideIcons.x, color: c.text),
                            splashRadius: 22,
                          ),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor: c.border,
                                  valueColor: AlwaysStoppedAnimation(c.danger),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_index + 1}/${mistakes.length}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? 40 : 24,
                          vertical: 16,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Mistake count badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color:
                                        c.danger.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(LucideIcons.refreshCw,
                                          size: 14, color: c.danger),
                                      const SizedBox(width: 6),
                                      Text(
                                        context.t('ui.missed_time', {'v0': (m.wrongCount).toString()}),
                                        style: DbType.caption.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: c.danger,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Question
                                Text(
                                  m.question,
                                  style: TextStyle(
                                    fontSize: 22,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                    color: c.text,
                                  ),
                                ),

                                if (m.imageUrl != null) ...[
                                  const SizedBox(height: 16),
                                  Center(
                                    child: DuoImage(
                                      src: m.imageUrl,
                                      width: 220,
                                      height: 220,
                                      radius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 24),

                                // Options
                                ...m.options.map((opt) {
                                  final selected = _selected == opt;
                                  final isCorrect = opt == m.correctAnswer;
                                  final showFeedback = _lastCorrect != null;

                                  Color bg = c.surface;
                                  Color border = c.border;
                                  if (showFeedback && isCorrect) {
                                    bg = c.success.withValues(alpha: 0.1);
                                    border = c.success;
                                  } else if (showFeedback &&
                                      selected &&
                                      !isCorrect) {
                                    bg = c.danger.withValues(alpha: 0.1);
                                    border = c.danger;
                                  } else if (selected) {
                                    bg = c.info.withValues(alpha: 0.12);
                                    border = c.info;
                                  }

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: GestureDetector(
                                      onTap: showFeedback
                                          ? null
                                          : () {
                                              sfx('tap');
                                              setState(() => _selected = opt);
                                            },
                                      child: Container(
                                        padding: const EdgeInsets.all(18),
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border(
                                            top: BorderSide(
                                                color: border, width: 2),
                                            left: BorderSide(
                                                color: border, width: 2),
                                            right: BorderSide(
                                                color: border, width: 2),
                                            bottom: BorderSide(
                                                color: border, width: 4),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                opt,
                                                style: DbType.bodyLg.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: c.text,
                                                ),
                                              ),
                                            ),
                                            if (showFeedback && isCorrect)
                                              Icon(LucideIcons.checkCircle,
                                                  color: c.success, size: 22),
                                            if (showFeedback &&
                                                selected &&
                                                !isCorrect)
                                              Icon(LucideIcons.x,
                                                  color: c.danger, size: 22),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),

                                const SizedBox(height: 24),

                                if (_lastCorrect == null)
                                  DuoButton(
                                    label: context.t('lesson.check'),
                                    onPressed: _selected != null
                                        ? () => _check(mistakes)
                                        : null,
                                    variant: _selected != null
                                        ? DuoButtonVariant.primary
                                        : DuoButtonVariant.locked,
                                    size: DuoButtonSize.lg,
                                    fullWidth: true,
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: _lastCorrect == true
                                          ? c.success
                                              .withValues(alpha: 0.1)
                                          : c.danger
                                              .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      _lastCorrect == true
                                          ? context.t('auto.correct')
                                          : context.t('ui.correct_687811', {'v0': (m.correctAnswer).toString()}),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: _lastCorrect == true
                                            ? c.success
                                            : c.danger,
                                      ),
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
          },
        ),
      ),
    );
  }
}

Widget _backButton(DbColors c, VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: DbRadius.rMd,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: DbRadius.rMd,
          border: Border.all(color: c.border, width: 2),
        ),
        child: Icon(LucideIcons.arrowLeft, color: c.text, size: 22),
      ),
    ),
  );
}
