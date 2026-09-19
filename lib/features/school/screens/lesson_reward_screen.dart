import 'package:flutter/material.dart';

/// Reward screen after finishing a lesson.
/// Mirrors React's `RewardScreen` in `src/pages/school/Lesson.jsx`.
///
/// Expected shape of [result]:
/// {
///   "score": 0.85,
///   "xp_earned": N,
///   "gems_earned": N,
///   "stats": { "all_time_correct": N, "all_time_total": N },
///   "next_lesson": { "id": "..", "title_ar": "..", "title_en": ".." },
///   "unit_summary": { "is_complete": bool, "done": N, "total": N },
///   "adventure": {
///     "just_unlocked": bool,
///     "location_reward": { "xp": N, "gems": N },
///     "steps_within_segment": N,
///     "quests_claimed": [ { "quest_id": "..", "title_en": "..", "title_ar": "..",
///                            "reward_xp": N, "reward_gems": N, "reward_item_id": .. } ]
///   }
/// }
class LessonRewardScreen extends StatelessWidget {
  const LessonRewardScreen({
    super.key,
    required this.result,
    required this.lessonTitle,
    this.isArabic = false,
    this.onNext,
    this.onRetryWrong,
    this.onReview,
    this.onSeeMap,
    this.onBackToSubjects,
  });

  final Map<String, dynamic> result;
  final String lessonTitle;
  final bool isArabic;

  /// Called with the next lesson's id when the user taps "Next lesson".
  final void Function(String nextLessonId)? onNext;
  final VoidCallback? onRetryWrong;
  final VoidCallback? onReview;
  final VoidCallback? onSeeMap;
  final VoidCallback? onBackToSubjects;

  // ── Accent colors (Tailwind equivalents) ────────────────────────────
  static const _emerald600 = Color(0xFF059669);
  static const _emerald700 = Color(0xFF047857);
  static const _emerald900 = Color(0xFF064E3B);
  static const _emerald50  = Color(0xFFECFDF5);
  static const _emerald100 = Color(0xFFD1FAE5);
  static const _emerald200 = Color(0xFFA7F3D0);
  static const _sky900     = Color(0xFF0C4A6E);
  static const _sky800     = Color(0xFF075985);
  static const _sky200     = Color(0xFFBAE6FD);
  static const _sky50      = Color(0xFFF0F9FF);
  static const _violet900  = Color(0xFF4C1D95);
  static const _violet200  = Color(0xFFDDD6FE);
  static const _violet50   = Color(0xFFF5F3FF);
  static const _amber900   = Color(0xFF78350F);
  static const _amber800   = Color(0xFF92400E);
  static const _amber200   = Color(0xFFFDE68A);
  static const _amber50    = Color(0xFFFFFBEB);
  static const _amber500   = Color(0xFFF59E0B);
  static const _rose700    = Color(0xFFBE123C);
  static const _rose200    = Color(0xFFFECDD3);
  static const _rose50     = Color(0xFFFFF1F2);
  static const _zinc200    = Color(0xFFE4E4E7);
  static const _zinc300    = Color(0xFFD4D4D8);
  static const _zinc500    = Color(0xFF71717A);
  static const _zinc600    = Color(0xFF52525B);
  static const _zinc700    = Color(0xFF3F3F46);
  static const _zinc900    = Color(0xFF18181B);

  @override
  Widget build(BuildContext context) {
    final adv = (result['adventure'] as Map?)?.cast<String, dynamic>() ?? {};
    final quests = ((adv['quests_claimed'] as List?) ?? []).cast<Map>();
    final steps = (adv['steps_within_segment'] as num?)?.toInt();

    final nextLesson = (result['next_lesson'] as Map?)?.cast<String, dynamic>();
    final unitSummary = (result['unit_summary'] as Map?)?.cast<String, dynamic>();

    final score = (result['score'] as num?)?.toDouble() ?? 1.0;
    final stats = (result['stats'] as Map?)?.cast<String, dynamic>() ?? {};
    final correct = (stats['all_time_correct'] as num?)?.toInt() ?? 0;
    final total = (stats['all_time_total'] as num?)?.toInt() ?? 0;
    final scorePct = (score * 100).round();
    final isPerfect = total > 0 && correct == total;
    final missedCount = total - correct;
    final isUnitComplete = unitSummary?['is_complete'] == true;

    final xpEarned = (result['xp_earned'] as num?)?.toInt() ?? 0;
    final gemsEarned = (result['gems_earned'] as num?)?.toInt() ?? 0;

    final nextTitle = isArabic
        ? (nextLesson?['title_ar'] ?? nextLesson?['title_en'] ?? nextLesson?['id'])
        : (nextLesson?['title_en'] ?? nextLesson?['title_ar'] ?? nextLesson?['id']);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
              children: [
                // ═══ Main card ═══
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: _zinc200),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      // Trophy circle
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: _emerald50,
                          shape: BoxShape.circle,
                          border: Border.all(color: _emerald200, width: 6),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.emoji_events,
                            size: 30, color: _emerald600),
                      ),

                      const SizedBox(height: 16),

                      // Title
                      Text(
                        isUnitComplete
                            ? (isArabic ? '🎉 اكتملت الوحدة!' : '🎉 Unit complete!')
                            : (isArabic ? 'أحسنت! اكتمل الدرس' : 'Lesson complete'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                          color: _zinc900,
                        ),
                      ),

                      // Score line
                      if (total > 0) ...[
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            text: isArabic ? 'النتيجة: ' : 'Score: ',
                            style: const TextStyle(fontSize: 14, color: _zinc600),
                            children: [
                              TextSpan(
                                text: '$correct/$total ($scorePct%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isPerfect
                                      ? _emerald700
                                      : scorePct >= 70
                                          ? const Color(0xFFB45309)
                                          : _rose700,
                                ),
                              ),
                              if (isPerfect)
                                const TextSpan(text: '  ⭐'),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],

                      // Unit summary
                      if (isUnitComplete && unitSummary != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          isArabic
                              ? 'أكملت ${unitSummary['done']} من ${unitSummary['total']} دروس'
                              : 'You finished ${unitSummary['done']} of ${unitSummary['total']} lessons',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _emerald700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],

                      const SizedBox(height: 24),

                      // XP / Gems cards
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _emerald50,
                                border: Border.all(color: _emerald200),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.bolt,
                                          size: 14, color: _emerald700),
                                      const SizedBox(width: 4),
                                      Text(
                                        isArabic ? 'نقاط الخبرة' : 'XP earned',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: _emerald700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('+$xpEarned',
                                      style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        color: _emerald900,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      )),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _sky50,
                                border: Border.all(color: _sky200),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.diamond,
                                          size: 14, color: _sky800),
                                      const SizedBox(width: 4),
                                      Text(
                                        isArabic ? 'الجواهر' : 'Gems',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: _sky800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('+$gemsEarned',
                                      style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        color: _sky900,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      )),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Quests
                      if (quests.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _violet50,
                            border: Border.all(color: _violet200),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.receipt_long,
                                      size: 16, color: _violet900),
                                  const SizedBox(width: 8),
                                  Text(
                                    isArabic
                                        ? (quests.length > 1
                                            ? 'مهام مكتملة'
                                            : 'مهمة مكتملة')
                                        : 'Quest${quests.length > 1 ? 's' : ''} complete',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: _violet900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              for (final q in quests)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (q['title_en'] ?? q['title_ar'] ?? '').toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: _violet900,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '+${q['reward_xp'] ?? 0} XP · +${q['reward_gems'] ?? 0} 💎',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6D28D9),
                                          fontFeatures: [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],

                      // New location unlocked
                      if (adv['just_unlocked'] == true &&
                          adv['location_reward'] != null) ...[
                        const SizedBox(height: 12),
                        Builder(builder: (_) {
                          final lr = (adv['location_reward'] as Map).cast<String, dynamic>();
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _amber50,
                              border: Border.all(color: _amber200),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.location_on,
                                        size: 16, color: _amber900),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'تم فتح موقع جديد!'
                                          : 'New location unlocked',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: _amber900,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '+${lr['xp'] ?? 0} XP · +${lr['gems'] ?? 0} ${isArabic ? "جوهرة" : "gems"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _amber800,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],

                      // Steps indicator
                      if (steps != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 3; i++) ...[
                              Container(
                                width: 20,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i < steps
                                      ? const Color(0xFF10B981)
                                      : _zinc200,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              if (i < 2) const SizedBox(width: 4),
                            ],
                            const SizedBox(width: 10),
                            Text(
                              isArabic
                                  ? '$steps/3 خطوات حتى الموقع التالي'
                                  : '$steps/3 steps to the next location',
                              style: const TextStyle(
                                fontSize: 12,
                                color: _zinc500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ═══ Actions ═══
                if (nextLesson != null && nextTitle != null) ...[
                  _PrimaryAction(
                    icon: Icons.chevron_right,
                    label: isArabic
                        ? 'الدرس التالي: $nextTitle'
                        : 'Next lesson: $nextTitle',
                    onTap: () => onNext?.call(nextLesson['id'].toString()),
                  ),
                  const SizedBox(height: 8),
                ],

                if (isUnitComplete && nextLesson == null) ...[
                  _PrimaryAction(
                    icon: Icons.emoji_events,
                    label: isArabic
                        ? 'أنهيت الوحدة — عد إلى المواد'
                        : 'Unit done — back to subjects',
                    onTap: onBackToSubjects,
                  ),
                  const SizedBox(height: 8),
                ],

                if (missedCount > 0 && onReview != null) ...[
                  _OutlineAction(
                    icon: Icons.cancel_outlined,
                    iconColor: _rose700,
                    label: isArabic
                        ? 'راجع إجاباتك ($missedCount)'
                        : 'Review your answers ($missedCount)',
                    borderColor: _zinc300,
                    onTap: onReview,
                  ),
                  const SizedBox(height: 8),
                ],

                if (missedCount > 0 && onRetryWrong != null) ...[
                  _OutlineAction(
                    icon: Icons.refresh,
                    iconColor: _amber800,
                    label: isArabic
                        ? 'أعد المحاولة على $missedCount سؤال'
                        : 'Try $missedCount missed question${missedCount > 1 ? 's' : ''}',
                    borderColor: _amber200,
                    background: _amber50,
                    textColor: _amber900,
                    onTap: onRetryWrong,
                  ),
                  const SizedBox(height: 8),
                ],

                // Map / Subjects row
                Row(
                  children: [
                    if (onSeeMap != null)
                      Expanded(
                        child: _OutlineAction(
                          icon: Icons.explore_outlined,
                          label: isArabic ? 'الخريطة' : 'Map',
                          borderColor: _zinc300,
                          onTap: onSeeMap,
                        ),
                      ),
                    if (onSeeMap != null && onBackToSubjects != null)
                      const SizedBox(width: 8),
                    if (onBackToSubjects != null)
                      Expanded(
                        child: _OutlineAction(
                          label: isArabic ? 'المواد' : 'Subjects',
                          borderColor: _zinc300,
                          onTap: onBackToSubjects,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                Center(
                  child: Text(
                    lessonTitle,
                    style: const TextStyle(fontSize: 12, color: _zinc500),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.icon,
    required this.label,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF059669),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({
    required this.label,
    required this.borderColor,
    this.icon,
    this.iconColor,
    this.background,
    this.textColor,
    this.onTap,
  });

  final String label;
  final Color borderColor;
  final IconData? icon;
  final Color? iconColor;
  final Color? background;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: iconColor ?? const Color(0xFF3F3F46)),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: textColor ?? const Color(0xFF27272A),
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: background ?? Colors.white,
          side: BorderSide(color: borderColor, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: child,
      ),
    );
  }
}
