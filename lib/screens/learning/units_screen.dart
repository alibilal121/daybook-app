import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/unit.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';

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
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(widget.courseName ?? 'Units'),
        actions: [
          if (widget.courseName != null)
            IconButton(
              onPressed: () => Navigator.pushNamed(
                context,
                '/progress',
                arguments: {
                  'courseId': widget.courseId,
                  'courseName': widget.courseName ?? 'Course',
                },
              ),
              icon: const Icon(LucideIcons.lineChart, size: 20),
              tooltip: 'Progress',
            ),
        ],
      ),
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final units = lp.unitsFor(widget.courseId);
            final loading = lp.loadingProgress && units.isEmpty;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                    vertical: wide ? DbSpace.x8 : DbSpace.x5,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            units.isEmpty
                                ? 'Loading…'
                                : '${units.length} units · ${units.fold<int>(0, (s, u) => s + u.vocabCount)} words',
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x6),

                          AnimatedSwitcher(
                            duration: DbMotion.base,
                            switchInCurve: DbMotion.easeOut,
                            switchOutCurve: DbMotion.easeIn,
                            child: loading
                                ? Column(
                                    key: const ValueKey('loading'),
                                    children: const [
                                      DbCourseCardSkeleton(),
                                      SizedBox(height: DbSpace.x3),
                                      DbCourseCardSkeleton(),
                                      SizedBox(height: DbSpace.x3),
                                      DbCourseCardSkeleton(),
                                    ],
                                  )
                                : units.isEmpty
                                    ? DbEmptyState(
                                        key: const ValueKey('empty'),
                                        icon: LucideIcons.bookOpen,
                                        title: 'No units yet',
                                        body: 'This course has no units yet.',
                                        actionLabel: 'Retry',
                                        onAction: () => lp.loadUnits(
                                            widget.courseId, force: true),
                                      )
                                    : Column(
                                        key: const ValueKey('loaded'),
                                        children: [
                                          for (final u in units)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: DbSpace.x3),
                                              child: _UnitRow(
                                                unit: u,
                                                completed:
                                                    lp.isUnitCompleted(u.id),
                                                onTap: () => Navigator.pushNamed(
                                                  context,
                                                  '/lessons',
                                                  arguments: {
                                                    'unitId': u.id,
                                                    'unitTitle': u.title,
                                                  },
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                          ),

                          const SizedBox(height: DbSpace.x8),

                          if (units.isNotEmpty)
                            DbButton(
                              label: 'Back to learn',
                              variant: DbButtonVariant.secondary,
                              size: DbButtonSize.lg,
                              expand: true,
                              onPressed: () => Navigator.pushReplacementNamed(
                                context,
                                '/learn',
                              ),
                            ),

                          const SizedBox(height: DbSpace.x6),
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

class _UnitRow extends StatelessWidget {
  const _UnitRow({
    required this.unit,
    required this.onTap,
    this.completed = false,
    this.locked = false,
  });

  final Unit unit;
  final bool completed;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accent = completed ? c.success : (locked ? c.textFaint : c.primary);
    final icon = completed
        ? LucideIcons.checkCircle
        : (locked ? LucideIcons.lock : LucideIcons.bookOpen);

    return Opacity(
      opacity: locked ? 0.55 : 1.0,
      child: DbCard(
        onTap: locked ? null : onTap,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: DbRadius.rLg,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: DbSpace.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('UNIT ${unit.orderNumber}',
                      style: DbType.label.copyWith(color: c.textFaint)),
                  const SizedBox(height: 3),
                  Text(unit.title, style: DbType.titleLg.copyWith(color: c.text)),
                  if (unit.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      unit.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${unit.vocabCount} words',
                    style: DbType.label.copyWith(color: c.textMuted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            if (!locked)
              Icon(LucideIcons.chevronRight, color: c.textFaint, size: 22),
          ],
        ),
      ),
    );
  }
}
