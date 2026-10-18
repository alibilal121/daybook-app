part of 'today_tab.dart';

class _UpNextHero extends StatelessWidget {
  const _UpNextHero({required this.next});
  final _Next next;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    const white = Colors.white;
    final p = next.progress ?? 0;

    return Padding(
      padding: const EdgeInsets.only(top: _kGap),
      child: DayPressable(
        onTap: next.onTap == null ? null : () => next.onTap!(context),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.primary, Color.lerp(c.primary, c.accent, 0.75)!],
            ),
            boxShadow: [
              BoxShadow(
                color: c.primary.withValues(alpha: 0.30),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -60,
                child: DayBlob(size: 190, color: white.withValues(alpha: 0.12)),
              ),
              Positioned(
                left: -40,
                bottom: -80,
                child: DayBlob(size: 170, color: white.withValues(alpha: 0.07)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                                decoration: BoxDecoration(
                                  color: white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(next.icon, size: 13, color: white),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        next.eyebrow,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: DbType.caption.copyWith(
                                          color: white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                next.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.titleLg.copyWith(
                                  color: white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.2,
                                ),
                              ),
                              if (next.subtitle != null &&
                                  next.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  next.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(
                                    color: white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(start: 3),
                            child: Icon(LucideIcons.play,
                                size: 32, color: c.primary),
                          ),
                        ),
                      ],
                    ),
                    if (p > 0) ...[
                      const SizedBox(height: 18),
                      DayProgressBar(
                        value: p,
                        track: white.withValues(alpha: 0.22),
                        fill: white,
                        height: 7,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _tx(context, 'today.percentComplete', '{n}% complete',
                            {'n': '${(p * 100).round()}'}),
                        style: DbType.caption.copyWith(
                          color: white.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpNextRow extends StatelessWidget {
  const _UpNextRow({required this.next});
  final _Next next;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DayPressable(
      onTap: next.onTap == null ? null : () => next.onTap!(context),
      child: DaySurface(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            DayIconTile(icon: next.icon, tint: next.tint, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    next.eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(
                      color: next.tint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    next.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.body.copyWith(
                      color: c.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(dayChevron(context), size: 20, color: c.textFaint),
          ],
        ),
      ),
    );
  }
}

// ── Today: daily goal + quests ───────────────────────────────────────────
