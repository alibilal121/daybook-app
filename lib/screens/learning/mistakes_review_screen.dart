import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/audio/sound_service.dart';
import '../../models/practice.dart';
import '../../providers/practice_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/common/empty_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/media/duo_image.dart';

class MistakesReviewScreen extends StatefulWidget {
  const MistakesReviewScreen({super.key});

  @override
  State<MistakesReviewScreen> createState() => _MistakesReviewScreenState();
}

class _MistakesReviewScreenState extends State<MistakesReviewScreen> {
  int _index = 0;
  String? _selected;
  bool? _lastCorrect;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadMistakes(force: true);
    });
  }

  Future<void> _check(List<MistakeItem> mistakes) async {
    if (_selected == null) return;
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
      });
    } else {
      // Done — go back
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final mistakes = pp.mistakes;

            if (pp.loadingMistakes && mistakes.isEmpty) {
              return const LoadingView(message: 'Loading mistakes…');
            }

            if (mistakes.isEmpty) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Row(
                      children: [
                        _backButton(() => Navigator.pop(context)),
                        const SizedBox(width: 8),
                        Text('REVIEW', style: AppText.dateLine(p.slate)),
                      ],
                    ),
                  ),
                  const Expanded(
                    child: EmptyView(
                      icon: '✨',
                      title: 'No mistakes yet!',
                      message:
                          'Keep learning — anything you get wrong will appear here.',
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
                            icon: Icon(Icons.close_rounded, color: p.ink),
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
                                  backgroundColor: AppColors.neutral200,
                                  valueColor: const AlwaysStoppedAnimation(
                                      AppColors.rose),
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
                              color: p.slate,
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
                                        AppColors.rose.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.refresh_rounded,
                                          size: 14, color: AppColors.rose),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Missed ${m.wrongCount} time${m.wrongCount == 1 ? "" : "s"}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.rose,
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
                                    color: p.ink,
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

                                  Color bg = Colors.white;
                                  Color border = AppColors.neutral200;
                                  if (showFeedback && isCorrect) {
                                    bg = AppColors.green.withValues(alpha: 0.1);
                                    border = AppColors.green;
                                  } else if (showFeedback &&
                                      selected &&
                                      !isCorrect) {
                                    bg = AppColors.rose.withValues(alpha: 0.1);
                                    border = AppColors.rose;
                                  } else if (selected) {
                                    bg = AppColors.skyLight;
                                    border = AppColors.sky;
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
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.neutral700,
                                                ),
                                              ),
                                            ),
                                            if (showFeedback && isCorrect)
                                              const Icon(
                                                  Icons.check_circle_rounded,
                                                  color: AppColors.green,
                                                  size: 22),
                                            if (showFeedback &&
                                                selected &&
                                                !isCorrect)
                                              const Icon(Icons.cancel_rounded,
                                                  color: AppColors.rose,
                                                  size: 22),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),

                                const SizedBox(height: 24),

                                if (_lastCorrect == null)
                                  DuoButton(
                                    label: 'Check',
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
                                          ? AppColors.green
                                              .withValues(alpha: 0.1)
                                          : AppColors.rose
                                              .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      _lastCorrect == true
                                          ? '✓ Correct!'
                                          : '✗ Correct: ${m.correctAnswer}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: _lastCorrect == true
                                            ? AppColors.greenDark
                                            : AppColors.roseDark,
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

Widget _backButton(VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neutral200, width: 2),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.neutral700, size: 22),
      ),
    ),
  );
}
