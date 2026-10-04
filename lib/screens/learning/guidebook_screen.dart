import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/practice_provider.dart';
import '../../theme/app_theme.dart' show daybookDateLine;
import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

class GuidebookScreen extends StatefulWidget {
  final String unitId;
  final String? unitTitle;

  const GuidebookScreen({
    super.key,
    required this.unitId,
    this.unitTitle,
  });

  @override
  State<GuidebookScreen> createState() => _GuidebookScreenState();
}

class _GuidebookScreenState extends State<GuidebookScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadGuidebook(widget.unitId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final g = pp.guidebookFor(widget.unitId);

            Widget child;
            if (g == null) {
              if (pp.guidebookFailed(widget.unitId)) {
                child = DbEmptyState(
                  key: const ValueKey('error'),
                  icon: LucideIcons.wifiOff,
                  title: "Couldn't load guidebook",
                  body: 'Check your connection and try again.',
                  actionLabel: context.t('common.retry'),
                  onAction: () =>
                      context.read<PracticeProvider>().loadGuidebook(widget.unitId),
                );
              } else {
                child = const Padding(
                  key: ValueKey('loading'),
                  padding: EdgeInsets.all(DbSpace.x4),
                  child: DbListSkeleton(rows: 4, showAvatar: false),
                );
              }
            } else {
              child = LayoutBuilder(
                key: const ValueKey('loaded'),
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
                        constraints: const BoxConstraints(maxWidth: 800),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _backButton(c, () => Navigator.pop(context)),
                                const SizedBox(width: DbSpace.x2),
                                Text(context.t('learn.guidebook').toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
                              ],
                            ),
                            const SizedBox(height: DbSpace.x3),
                            Text(daybookDateLine(Localizations.localeOf(context).languageCode == 'ar'), style: DbType.label.copyWith(color: c.textMuted)),
                            const SizedBox(height: DbSpace.x2 + 2),
                            Text(
                              widget.unitTitle ?? g.title,
                              style: DbType.heading.copyWith(color: c.text),
                            ),
                            const SizedBox(height: DbSpace.x2),
                            Text(
                              context.t('auto.grammar_phrases_and_tips_for_this_unit'),
                              style: DbType.body.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: DbSpace.x8),
                            if (g.grammarNotes.isNotEmpty) ...[
                              _Section(
                                icon: LucideIcons.ruler,
                                title: context.t('learn.grammar'),
                                color: c.info,
                                body: g.grammarNotes,
                              ),
                              const SizedBox(height: DbSpace.x5),
                            ],
                            if (g.keyPhrases.isNotEmpty) ...[
                              _Section(
                                icon: LucideIcons.messageCircle,
                                title: context.t('learn.keyPhrases'),
                                color: c.success,
                                body: g.keyPhrases,
                              ),
                              const SizedBox(height: DbSpace.x5),
                            ],
                            if (g.tips.isNotEmpty)
                              _Section(
                                icon: LucideIcons.lightbulb,
                                title: context.t('learn.tips'),
                                color: c.warning,
                                body: g.tips,
                              ),
                            if (g.grammarNotes.isEmpty &&
                                g.keyPhrases.isEmpty &&
                                g.tips.isEmpty)
                              DbEmptyState(
                                icon: LucideIcons.bookOpen,
                                title: context.t('auto.no_guidebook_yet'),
                              ),
                            const SizedBox(height: DbSpace.x8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }

            return AnimatedSwitcher(
              duration: DbMotion.base,
              switchInCurve: DbMotion.easeOut,
              switchOutCurve: DbMotion.easeIn,
              child: child,
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final String body;

  const _Section({
    required this.icon,
    required this.title,
    required this.color,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.all(DbSpace.x5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: DbRadius.rXl,
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: DbSpace.x2 + 2),
              Text(title, style: DbType.titleLg.copyWith(color: color, fontSize: 18)),
            ],
          ),
          const SizedBox(height: DbSpace.x3 + 2),
          Text(
            body,
            style: DbType.bodyLg.copyWith(color: c.text, height: 1.55),
          ),
        ],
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
