import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/learning/unit_card.dart';

class UnitsScreen extends StatefulWidget {
  final String courseId;
  final String? courseName;

  const UnitsScreen({
    super.key,
    required this.courseId,
    this.courseName,
  });

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadUnits(widget.courseId, force: true);
      await lp.loadProgress();
      for (final u in lp.unitsFor(widget.courseId)) {
        await lp.loadLessons(u.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final units = lp.unitsFor(widget.courseId);

            return LayoutBuilder(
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
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Top bar with BACK button ──
                          Row(
                            children: [
                              // Back button — visible always
                              _BackButton(
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'COURSE',
                                style: AppText.dateLine(p.slate),
                              ),
                              const Spacer(),
                              // Progress shortcut
                              if (widget.courseName != null)
                                IconButton(
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    '/progress',
                                    arguments: {
                                      'courseId': widget.courseId,
                                      'courseName':
                                          widget.courseName ?? 'Course',
                                    },
                                  ),
                                  icon: Icon(Icons.insights_rounded,
                                      color: p.slate),
                                  splashRadius: 22,
                                  tooltip: 'Progress',
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Masthead
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text(
                            widget.courseName ?? 'Units',
                            style: AppText.sectionTitle(p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            units.isEmpty
                                ? 'Loading…'
                                : '${units.length} units · ${units.fold<int>(0, (s, u) => s + u.vocabCount)} words',
                            style: AppText.body(p.slate),
                          ),

                          const SizedBox(height: 28),

                          // Units list
                          if (lp.loadingProgress && units.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: LoadingView(message: 'Loading units…'),
                            )
                          else if (units.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: ErrorView(
                                message: 'No units yet.',
                                onRetry: () async {
                                  await lp.loadUnits(widget.courseId,
                                      force: true);
                                },
                              ),
                            )
                          else
                            ...units.asMap().entries.map((entry) {
                              final i = entry.key;
                              final u = entry.value;
                              final isCompleted = lp.isUnitCompleted(u.id);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: UnitCard(
                                  unit: u,
                                  completed: isCompleted,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/lessons',
                                    arguments: {
                                      'unitId': u.id,
                                      'unitTitle': u.title,
                                    },
                                  ),
                                ),
                              );
                            }),

                          const SizedBox(height: 32),

                          // Continue button at the bottom (optional)
                          if (units.isNotEmpty)
                            DuoButton(
                              label: 'Back to learn',
                              onPressed: () => Navigator.pushReplacementNamed(
                                context,
                                '/learn',
                              ),
                              variant: DuoButtonVariant.secondary,
                              size: DuoButtonSize.lg,
                              fullWidth: true,
                            ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ── Back button with Duolingo-style 3D look ────────
class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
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
            border: Border(
              top: BorderSide(color: AppColors.neutral200, width: 2),
              left: BorderSide(color: AppColors.neutral200, width: 2),
              right: BorderSide(color: AppColors.neutral200, width: 2),
              bottom: BorderSide(color: AppColors.neutral200, width: 4),
            ),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.neutral700,
            size: 22,
          ),
        ),
      ),
    );
  }
}
