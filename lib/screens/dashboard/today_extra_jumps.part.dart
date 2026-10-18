part of 'today_tab.dart';

class TodayJumpToSection extends StatelessWidget {
  const TodayJumpToSection({
    super.key,
    required this.pendingRequests,
    required this.onNavigate,
  });

  final int pendingRequests;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final all = _discoveryActions(context);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day)
        .difference(DateTime(2026, 1, 1))
        .inDays;
    final featured = all[day % all.length];

    // The challenge is a featured-only action; the other three frequent
    // shortcuts are shown unless they are today's featured action.
    final shortcuts = all
        .skip(1)
        .take(3)
        .where((a) => a.route != featured.route)
        .toList(growable: false);

    return DaySection(
      title: context.t('auto.jump_to'),
      child: DaySurface(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: Colors.transparent,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      featured.tint.withValues(alpha: .11),
                      featured.tint.withValues(alpha: .035),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: featured.tint.withValues(alpha: .13),
                  ),
                ),
                child: InkWell(
                  key: const ValueKey('home-featured-challenge'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onNavigate(featured.route),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(10, 10, 11, 10),
                    child: Row(
                      children: [
                        _JumpIcon(
                          icon: featured.icon,
                          color: featured.tint,
                          size: 43,
                          iconSize: 22,
                          solid: true,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isAr ? 'جرّب اليوم' : context.t('today.tryToday'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption.copyWith(
                                  color: featured.tint,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                featured.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.body.copyWith(
                                  color: c.text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.22,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          isAr
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          size: 17,
                          color: c.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (shortcuts.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(0, 9, 0, 9),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: Row(
                      children: [
                        for (final link in shortcuts)
                          Expanded(
                            child: InkWell(
                              key: ValueKey('home-shortcut-${link.route}'),
                              onTap: () => onNavigate(link.route),
                              borderRadius: BorderRadius.circular(13),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _JumpIcon(
                                      icon: link.icon,
                                      color: link.tint,
                                      size: 42,
                                      iconSize: 21,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      link.label,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: DbType.caption.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                        color: c.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Divider(height: 1, thickness: .7, color: c.border),
            ),
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(2, 9, 2, 8),
              child: Text(
                isAr ? 'أنشطة التعلم السريع' : context.t('ui.quick_activities'),
                maxLines: 2,
                style: DbType.caption.copyWith(
                  color: c.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TodayPracticeActivities(
              onNavigate: onNavigate,
              excludedRoute: featured.route,
            ),
          ],
        ),
      ),
    );
  }
}

class TodayPracticeActivities extends StatelessWidget {
  const TodayPracticeActivities({
    super.key,
    required this.onNavigate,
    this.excludedRoute,
  });

  final ValueChanged<String> onNavigate;
  final String? excludedRoute;

  static const routes = [
    '/learn/hear-it',
    '/match-madness',
    '/radio',
    '/speaking',
    '/side-quests',
  ];

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final actions = _discoveryActions(context);
    // Preserve the five-activity order and keep the daily featured item unique.
    final items = [
      for (final route in routes)
        for (final action in actions)
          if (action.route == route && route != excludedRoute) action,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 620 ? 4 : 2;
        const gap = 8.0;
        final tileWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: Material(
                  color: Colors.transparent,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: item.tint.withValues(alpha: .055),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: item.tint.withValues(alpha: .14),
                      ),
                    ),
                    child: InkWell(
                      key: ValueKey('home-activity-${item.route}'),
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => onNavigate(item.route),
                      child: Padding(
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(7, 7, 7, 7),
                        child: Row(
                          children: [
                            _JumpIcon(
                              icon: item.icon,
                              color: item.tint,
                              size: 34,
                              iconSize: 18,
                              solid: true,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                  color: c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Shared flat Lucide icon tile: used for challenge, shortcuts and actions.
class _JumpIcon extends StatelessWidget {
  const _JumpIcon({
    required this.icon,
    required this.color,
    required this.size,
    required this.iconSize,
    this.solid = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: solid ? .12 : .085),
        borderRadius: BorderRadius.circular(size * .30),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

// ── Keep exploring: Adventure + marketplace discovery + owned library ──────
