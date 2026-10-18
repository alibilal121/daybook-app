import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../core/i18n/l10n.dart';
import 'db_skeleton.dart';

/// A small shimmer bar sized to sit inside a button in place of its label.
class DbInlineShimmer extends StatelessWidget {
  const DbInlineShimmer({super.key, this.width = 60, this.height = 14});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DbShimmer(
        child: DbSkeletonBox(height: height, radius: DbRadius.sm),
      ),
    );
  }
}

/// Full-screen shimmer page used when a screen has no more specific shape.
class DbPageShimmer extends StatelessWidget {
  const DbPageShimmer({super.key, this.rows = 6, this.showAvatar = false});

  final int rows;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(DbSpace.x5),
      child: DbListSkeleton(rows: rows, showAvatar: showAvatar),
    );
  }
}

/// Shimmer form used on 2FA / phone-verify style screens.
class DbFormShimmer extends StatelessWidget {
  const DbFormShimmer({super.key, this.fields = 3});

  final int fields;

  @override
  Widget build(BuildContext context) {
    return DbShimmer(
        child: SingleChildScrollView(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < fields; i++) ...[
            const DbSkeletonBox(height: 56, radius: DbRadius.lg),
            const SizedBox(height: DbSpace.x4),
          ],
          const DbSkeletonBox(height: 48, radius: DbRadius.lg),
        ],
      ),
    ));
  }
}

/// Multi-column shimmer grid used on compare / grid screens.
class DbGridShimmer extends StatelessWidget {
  const DbGridShimmer({
    super.key,
    this.items = 8,
    this.columns = 2,
    this.aspect = 1.0,
  });

  final int items;
  final int columns;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    return DbShimmer(
        child: Padding(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: DbSpace.x3,
        crossAxisSpacing: DbSpace.x3,
        childAspectRatio: aspect,
        children: List.generate(
          items,
          (_) => const DbSkeletonBox(height: 120, radius: DbRadius.lg),
        ),
      ),
    ));
  }
}

/// One animation layer shared by online and locally rendered school lessons.
class DbLessonShimmer extends StatelessWidget {
  const DbLessonShimmer({super.key, this.showHeader = true});
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.t('common.loading'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: DbShimmer(
          child: ListView(
            padding: const EdgeInsets.all(20),
            physics: const NeverScrollableScrollPhysics(),
            children: [
              if (showHeader) ...[
                const Row(children: [
                  DbSkeletonBox(width: 36, height: 36, radius: 10),
                  SizedBox(width: 16),
                  Expanded(child: DbSkeletonBox(height: 10)),
                  SizedBox(width: 16),
                  DbSkeletonBox(width: 32, height: 12)
                ]),
                const SizedBox(height: 24),
              ],
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).dividerColor),
                    borderRadius: BorderRadius.circular(20)),
                child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                          widthFactor: .4, child: DbSkeletonBox(height: 10)),
                      SizedBox(height: 20),
                      DbSkeletonBox(height: 22),
                      SizedBox(height: 12),
                      FractionallySizedBox(
                          widthFactor: .7, child: DbSkeletonBox(height: 22)),
                      SizedBox(height: 24),
                      DbSkeletonBox(height: 108, radius: 14),
                    ]),
              ),
              for (var i = 0; i < 2; i++) ...[
                const SizedBox(height: 24),
                const FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: .45,
                    child: DbSkeletonBox(height: 16)),
                const SizedBox(height: 16),
                const DbSkeletonBox(height: 11),
                const SizedBox(height: 10),
                const DbSkeletonBox(height: 11),
                const SizedBox(height: 10),
                const FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: .78,
                    child: DbSkeletonBox(height: 11)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Book overview skeleton, matching its cover, progress, filters and lesson rows.
class DbBookLessonsShimmer extends StatelessWidget {
  const DbBookLessonsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Widget line(double factor, double height) => FractionallySizedBox(
        widthFactor: factor,
        alignment: AlignmentDirectional.centerStart,
        child: DbSkeletonBox(height: height));
    Widget surface(Widget child, {double padding = 16}) => Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(DbRadius.xl)),
        child: child);
    return Semantics(
        label: context.t('common.loading'),
        liveRegion: true,
        child: ExcludeSemantics(
            child: DbShimmer(
                child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            surface(
                Row(children: [
                  const DbSkeletonBox(width: 44, height: 60, radius: 12),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        line(.85, 18),
                        const SizedBox(height: 12),
                        line(.9, 10),
                        const SizedBox(height: 12),
                        line(.85, 6)
                      ])),
                  const SizedBox(width: 20),
                  Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surfaceAlt, width: 7)),
                      child: const Center(
                          child: DbSkeletonBox(width: 28, height: 12))),
                ]),
                padding: 20),
            const SizedBox(height: 10),
            surface(
                Row(children: [
                  const DbSkeletonBox(width: 16, height: 16),
                  const SizedBox(width: 12),
                  Expanded(child: line(.9, 10))
                ]),
                padding: 12),
            const SizedBox(height: 16),
            const DbSkeletonBox(height: 54, radius: 18),
            const SizedBox(height: 12),
            Row(children: [
              for (var i = 0; i < 4; i++) ...[
                const Expanded(child: DbSkeletonBox(height: 24, radius: 12)),
                if (i < 3) const SizedBox(width: 12)
              ]
            ]),
            const SizedBox(height: 24),
            Row(children: [
              const DbSkeletonBox(width: 86, height: 15),
              const SizedBox(width: 16),
              const Expanded(child: DbSkeletonBox(height: 1)),
              const SizedBox(width: 12),
              const DbSkeletonBox(width: 40, height: 10)
            ]),
            const SizedBox(height: 14),
            surface(Column(children: [
              Row(children: [
                const DbSkeletonBox(width: 24, height: 24),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      line(.95, 15),
                      const SizedBox(height: 10),
                      line(.6, 9),
                      const SizedBox(height: 12),
                      line(1, 6)
                    ])),
                const SizedBox(width: 12),
                const DbSkeletonBox(width: 32, height: 10)
              ]),
              for (var i = 0; i < 4; i++) ...[
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: DbSkeletonBox(height: 1)),
                Row(children: [
                  const DbSkeletonBox(width: 36, height: 36, radius: 12),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        line(i.isEven ? 0.9 : 0.65, 14),
                        const SizedBox(height: 12),
                        line(.55, 9)
                      ])),
                  const SizedBox(width: 16),
                  const DbSkeletonBox(width: 18, height: 20)
                ]),
              ],
            ])),
          ],
        ))));
  }
}

/// Contact/group details: avatar, title, member rows, and shared-media grid.
class DbContactInfoShimmer extends StatelessWidget {
  const DbContactInfoShimmer({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.t('common.loading'),
        child: ExcludeSemantics(
            child: DbShimmer(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(DbSpace.x5),
            child: Column(children: [
              const SizedBox(height: DbSpace.x2),
              const DbSkeletonCircle(size: 80),
              const SizedBox(height: DbSpace.x3),
              const DbSkeletonBox(width: 160, height: 18),
              const SizedBox(height: DbSpace.x2),
              const DbSkeletonBox(width: 100, height: 12),
              const SizedBox(height: DbSpace.x6),
              const DbListSkeleton(rows: 3),
              const SizedBox(height: DbSpace.x4),
              const DbGridShimmer(items: 6, columns: 3),
            ]),
          ),
        )),
      );
}
