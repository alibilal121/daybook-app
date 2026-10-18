part of 'today_tab.dart';

class _TodayCard extends StatefulWidget {
  const _TodayCard({
    required this.goal,
    required this.tick,
    required this.onGoalChanged,
  });
  final Map<String, dynamic> goal;
  final int tick;
  final Future<void> Function() onGoalChanged;

  @override
  State<_TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<_TodayCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _TodayCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) {
      // A provider's synchronous notifyListeners() cannot run while Flutter
      // is updating this widget (e.g. after pull-to-refresh / hot reload).
      // Defer the refresh until the current frame has finished building.
      final tick = widget.tick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && tick == widget.tick) _fetch(true);
      });
    }
  }

  void _fetch(bool force) {
    if (!mounted) return;
    try {
      context.read<GamificationProvider>().loadQuests(force: force);
    } catch (_) {}
  }

  void _editGoal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DailyGoalScreen(onComplete: widget.onGoalChanged),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final quests = context.watch<GamificationProvider>().quests;
    final goal = TodayGoal.fromJson(widget.goal);
    final done = goal.done;
    final target = goal.target;
    if (target <= 0 && quests.isEmpty) return const SizedBox.shrink();

    final questsDone = quests.where((q) => q.completed).length;
    final shown = quests.take(3).toList();

    return _Gap(
      child: DaySection(
        title: dayTr(context, 'today.today', 'Today'),
        child: DaySurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (target > 0)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _editGoal,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _GoalRow(done: done, target: target),
                    ),
                  ),
                ),
              if (target > 0 && shown.isNotEmpty)
                Divider(height: 1, color: c.border),
              if (shown.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 6, 2),
                  child: Row(
                    children: [
                      Text(
                        context.t('auto.daily_quests'),
                        style: DbType.body.copyWith(
                          color: c.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$questsDone/${quests.length}',
                        style: DbType.caption.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, DayDest.quests.route),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          context.t('home.viewAll'),
                          style: DbType.body.copyWith(
                            color: c.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final q in shown)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: _QuestRow(
                      icon: q.icon,
                      title: q.title,
                      current: q.currentValue,
                      target: q.targetValue,
                      progress: q.progress,
                      completed: q.completed,
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.done, required this.target});
  final int done;
  final int target;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final pct = (done / target).clamp(0.0, 1.0);
    final remaining = (target - done).clamp(0, target);
    final complete = done >= target;
    final segments = math.min(target, 10);

    return Row(
      children: [
        SizedBox(
          width: 78,
          height: 78,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => CustomPaint(
              painter: _RingPainter(
                value: v,
                track: c.primary.withValues(alpha: 0.12),
                a: complete ? DayTone.green : c.primary,
                b: complete ? DayTone.teal : c.accent,
              ),
              child: child,
            ),
            child: Center(
              child: complete
                  ? const Icon(LucideIcons.check,
                      size: 28, color: DayTone.green)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$done',
                          style: DbType.titleLg.copyWith(
                            color: c.text,
                            fontSize: 22,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '/ $target',
                          style: DbType.caption.copyWith(
                            color: c.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t('home.todayGoal'),
                      style: DbType.title.copyWith(
                        color: c.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(LucideIcons.pencil, size: 14, color: c.textFaint),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                complete
                    ? context.t('auto.completed_nice_work')
                    : _tx(context, 'today.lessonsLeft',
                        '{n} more lesson(s) to go', {'n': '$remaining'}),
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < segments; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300 + i * 80),
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < done
                              ? (complete ? DayTone.green : c.primary)
                              : c.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({
    required this.icon,
    required this.title,
    required this.current,
    required this.target,
    required this.progress,
    required this.completed,
  });
  final String icon;
  final String title;
  final int current;
  final int target;
  final double progress;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final tint = completed ? DayTone.green : DayTone.amber;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: EryduBadgeIcon(
            icon,
            size: 18,
            color: tint,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.body.copyWith(
                        color: completed ? c.textMuted : c.text,
                        fontWeight: FontWeight.w600,
                        decoration:
                            completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  completed
                      ? const Icon(LucideIcons.checkCircle,
                          size: 18, color: DayTone.green)
                      : Text(
                          '$current/$target',
                          style: DbType.caption.copyWith(
                            color: c.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ],
              ),
              const SizedBox(height: 6),
              DayProgressBar(
                value: progress,
                track: tint.withValues(alpha: 0.14),
                fill: tint,
                height: 5,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.track,
    required this.a,
    required this.b,
  });
  final double value;
  final Color track;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (value <= 0) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [a, b, a],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(
        rect, -math.pi / 2, 2 * math.pi * value.clamp(0.0, 1.0), false, paint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) =>
      o.value != value || o.track != track || o.a != a || o.b != b;
}

// ── Due for review ───────────────────────────────────────────────────────
