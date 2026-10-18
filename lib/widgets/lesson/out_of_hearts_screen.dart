import '../brand/erydu_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../db/db.dart';
import '../../core/i18n/l10n.dart';

/// Full-screen out-of-hearts page — matches React Lesson.jsx `outOfHearts` branch.
///
/// Shows:
///   💔 big emoji
///   "Out of hearts" title
///   correct-answer summary line
///   all-empty heart row
///   countdown to next refill
///   optional paid refill button (when hearts_refill_cost_xp > 0)
///   Quit button
class OutOfHeartsScreen extends StatefulWidget {
  const OutOfHeartsScreen({
    super.key,
    required this.correctCount,
    required this.heartsMax,
    required this.refillCostXp,
    required this.refillMinutes,
    required this.refillAmount,
    this.nextRefillAt,
    required this.onRefill,
    required this.onQuit,
  });

  final int correctCount;
  final int heartsMax;
  final int refillCostXp; // 0 = auto-only
  final int refillMinutes;
  final int refillAmount;
  final DateTime? nextRefillAt;
  final Future<void> Function() onRefill;
  final VoidCallback onQuit;

  @override
  State<OutOfHeartsScreen> createState() => _OutOfHeartsScreenState();
}

class _OutOfHeartsScreenState extends State<OutOfHeartsScreen> {
  Timer? _ticker;
  bool _refilling = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String? _countdown() {
    final at = widget.nextRefillAt;
    if (at == null) return null;
    final diff = at.difference(DateTime.now());
    if (diff.isNegative) return '00:00';
    final m = diff.inMinutes;
    final s = diff.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _doRefill() async {
    if (_refilling) return;
    setState(() => _refilling = true);
    try {
      await widget.onRefill();
    } finally {
      if (mounted) setState(() => _refilling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final paid = widget.refillCostXp > 0;
    final remaining = _countdown();
    final waiting = remaining != null && remaining != '00:00';

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x6, vertical: DbSpace.x8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   Center(
                    child: EryduArt('heart_broken',
                        size: 124,
                        fallback: '💔',
                        semanticLabel: context.t('auto.out_of_hearts')),
                  ),
                  const SizedBox(height: DbSpace.x5),
                  Text(
                    context.t('auto.out_of_hearts'),
                    textAlign: TextAlign.center,
                    style: DbType.display.copyWith(color: c.text),
                  ),
                  const SizedBox(height: DbSpace.x2),
                  Text(
                    context.t('ui.you_made_correct_answer_before_running_out', {'v0': (widget.correctCount).toString()}),
                    textAlign: TextAlign.center,
                    style: DbType.bodyLg.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: DbSpace.x8),

                  // Empty heart row
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: DbSpace.x2,
                    runSpacing: DbSpace.x2,
                    children: List.generate(widget.heartsMax, (_) {
                      return Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: c.danger.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: c.danger.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const EryduArt('heart_empty',
                            size: 26, fallback: '♡'),
                      );
                    }),
                  ),

                  // Countdown card
                  if (waiting) ...[
                    const SizedBox(height: DbSpace.x8),
                    DbCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x5,
                        vertical: DbSpace.x4,
                      ),
                      child: Column(
                        children: [
                          Text(context.t('ui.next_heart_in').toUpperCase(),
                              style: DbType.label.copyWith(color: c.textMuted)),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            remaining,
                            style: DbType.display
                                .copyWith(color: c.primary, fontSize: 40),
                          ),
                          if (widget.refillMinutes > 0) ...[
                            const SizedBox(height: DbSpace.x2),
                            Text(
                              context.t('ui.heart_every_min', {'v0': (widget.refillAmount).toString(), 'v2': (widget.refillMinutes).toString()}),
                              style: DbType.caption.copyWith(
                                color: c.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: DbSpace.x8),

                  // Paid refill
                  if (paid)
                    DbButton(
                      label: _refilling
                          ? context.t('auto.refilling')
                          : context.t('ui.refill_now_xp', {'v0': (widget.refillCostXp).toString()}),
                      icon: LucideIcons.heart,
                      variant: DbButtonVariant.primary,
                      size: DbButtonSize.lg,
                      expand: true,
                      loading: _refilling,
                      onPressed: _refilling ? null : _doRefill,
                    ),
                  if (paid) const SizedBox(height: DbSpace.x3),

                  // Quit
                  DbButton(
                    label: context.t('lesson.quit').toUpperCase(),
                    variant: DbButtonVariant.secondary,
                    size: DbButtonSize.lg,
                    expand: true,
                    onPressed: widget.onQuit,
                  ),

                  const SizedBox(height: DbSpace.x5),
                  Text(
                    paid
                        ? context.t('lesson.waitForHeart', {'time': (waiting ? remaining : 'a bit').toString()})
                        : context.t(
                            'auto.hearts_refill_automatically_over_time_no_xp_needed'),
                    textAlign: TextAlign.center,
                    style: DbType.caption.copyWith(
                      color: c.textFaint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
