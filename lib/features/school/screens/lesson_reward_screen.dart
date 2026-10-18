import '../../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/i18n/l10n.dart';
import '../../../widgets/db/db.dart';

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

  @override
  Widget build(BuildContext context) {
    // ── Reward-card accents, mapped onto the shared token set ──
    final c = DbColors.of(context);
    final emerald900 = c.primary;
    final emerald700 = c.primary;
    final emerald200 = c.primary.withValues(alpha: 0.30);
    final emerald50 = c.primarySubtle;
    final sky900 = c.info;
    final sky800 = c.info;
    final sky200 = c.info.withValues(alpha: 0.30);
    final sky50 = c.info.withValues(alpha: 0.08);
    final violet900 = c.accent;
    final violet200 = c.accent.withValues(alpha: 0.30);
    final violet50 = c.accent.withValues(alpha: 0.08);
    final amber900 = c.warning;
    final amber800 = c.warning;
    final amber200 = c.warning.withValues(alpha: 0.30);
    final amber50 = c.warning.withValues(alpha: 0.08);
    final rose700 = c.danger;
    final zinc200 = c.border;
    final zinc300 = c.borderStrong;
    final zinc500 = c.textFaint;
    final zinc600 = c.textMuted;
    final zinc900 = c.text;

    final adv = (result['adventure'] as Map?)?.cast<String, dynamic>() ?? {};
    final quests = ((adv['quests_claimed'] as List?) ?? []).cast<Map>();
    final steps = (adv['steps_within_segment'] as num?)?.toInt();

    final nextLesson = (result['next_lesson'] as Map?)?.cast<String, dynamic>();
    final unitSummary =
        (result['unit_summary'] as Map?)?.cast<String, dynamic>();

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
        ? (nextLesson?['title_ar'] ??
            nextLesson?['title_en'] ??
            nextLesson?['id'])
        : (nextLesson?['title_en'] ??
            nextLesson?['title_ar'] ??
            nextLesson?['id']);

    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
              children: [
                // ═══ Main card ═══
                DbCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Trophy circle
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: emerald50,
                          shape: BoxShape.circle,
                          border: Border.all(color: emerald200, width: 6),
                        ),
                        alignment: Alignment.center,
                        child:
                            const EryduArt('trophy', size: 53, fallback: '🏆'),
                      ),

                      const SizedBox(height: 16),

                      // Title
                      Text(
                        isUnitComplete
                            ? (isArabic
                                ? '🎉 اكتملت الوحدة!'
                                : '🎉 Unit complete!')
                            : (isArabic
                                ? 'أحسنت! اكتمل الدرس'
                                : context.t('learn.lessonComplete')),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                          color: zinc900,
                        ),
                      ),

                      // Score line
                      if (total > 0) ...[
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            text: isArabic ? 'النتيجة: ' : context.t('auto.score'),
                            style: TextStyle(fontSize: 14, color: zinc600),
                            children: [
                              TextSpan(
                                text: '$correct/$total ($scorePct%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isPerfect
                                      ? emerald700
                                      : scorePct >= 70
                                          ? amber800
                                          : rose700,
                                ),
                              ),
                              if (isPerfect) const TextSpan(text: '  ⭐'),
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
                              : context.t('ui.you_finished_of_lessons', {'v0': (unitSummary['done']).toString(), 'v1': (unitSummary['total']).toString()}),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: emerald700,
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
                                color: emerald50,
                                border: Border.all(color: emerald200),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const EryduArt('lightning',
                                          size: 22, fallback: '⚡'),
                                      const SizedBox(width: 4),
                                      Text(
                                        isArabic
                                            ? 'نقاط الخبرة'
                                            : context.t('game.xpEarned'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: emerald700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('+$xpEarned',
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        color: emerald900,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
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
                                color: sky50,
                                border: Border.all(color: sky200),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const EryduArt('gem',
                                          size: 22, fallback: '💎'),
                                      const SizedBox(width: 4),
                                      Text(
                                        isArabic
                                            ? 'الجواهر'
                                            : context.t('game.gems'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: sky800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('+$gemsEarned',
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w600,
                                        color: sky900,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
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
                            color: violet50,
                            border: Border.all(color: violet200),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const EryduArt('gift',
                                      size: 23, fallback: '🎁'),
                                  const SizedBox(width: 8),
                                  Text(
                                    isArabic
                                        ? (quests.length > 1
                                            ? 'مهام مكتملة'
                                            : 'مهمة مكتملة')
                                        : context.t('ui.quest_complete'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: violet900,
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
                                          (q['title_en'] ?? q['title_ar'] ?? '')
                                              .toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: violet900,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        context.t('ui.xp_866b6c', {'v0': (q['reward_xp'] ?? 0).toString(), 'v1': (q['reward_gems'] ?? 0).toString()}),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6D28D9),
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ],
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
                          final lr = (adv['location_reward'] as Map)
                              .cast<String, dynamic>();
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: amber50,
                              border: Border.all(color: amber200),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const EryduArt('world_map',
                                        size: 24, fallback: '🗺️'),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'تم فتح موقع جديد!'
                                          : context
                                              .t('auto.new_location_unlocked'),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: amber900,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context.t('ui.xp_0691a1', {'v0': (lr['xp'] ?? 0).toString(), 'v1': (lr['gems'] ?? 0).toString(), 'v2': (isArabic ? "جوهرة" : "gems").toString()}),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: amber800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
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
                                      : zinc200,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              if (i < 2) const SizedBox(width: 4),
                            ],
                            const SizedBox(width: 10),
                            Text(
                              isArabic
                                  ? '$steps/3 خطوات حتى الموقع التالي'
                                  : context.t('ui.3_steps_to_the_next_location', {'v0': (steps).toString()}),
                              style: TextStyle(
                                fontSize: 12,
                                color: zinc500,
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
                    icon: LucideIcons.chevronRight,
                    label: isArabic
                        ? 'الدرس التالي: $nextTitle'
                        : context.t('ui.next_lesson', {'v0': (nextTitle).toString()}),
                    onTap: () => onNext?.call(nextLesson['id'].toString()),
                  ),
                  const SizedBox(height: 8),
                ],

                if (isUnitComplete && nextLesson == null) ...[
                  _PrimaryAction(
                    icon: LucideIcons.trophy,
                    label: isArabic
                        ? 'أنهيت الوحدة — عد إلى المواد'
                        : context.t('auto.unit_done_back_to_subjects'),
                    onTap: onBackToSubjects,
                  ),
                  const SizedBox(height: 8),
                ],

                if (missedCount > 0 && onReview != null) ...[
                  _OutlineAction(
                    icon: LucideIcons.x,
                    iconColor: rose700,
                    label: isArabic
                        ? 'راجع إجاباتك ($missedCount)'
                        : context.t('ui.review_your_answers', {'v0': (missedCount).toString()}),
                    borderColor: zinc300,
                    onTap: onReview,
                  ),
                  const SizedBox(height: 8),
                ],

                if (missedCount > 0 && onRetryWrong != null) ...[
                  _OutlineAction(
                    icon: LucideIcons.refreshCw,
                    iconColor: amber800,
                    label: isArabic
                        ? 'أعد المحاولة على $missedCount سؤال'
                        : context.t('ui.try_missed_question', {'v0': (missedCount).toString()}),
                    borderColor: amber200,
                    background: amber50,
                    textColor: amber900,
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
                          icon: LucideIcons.compass,
                          label: isArabic ? 'الخريطة' : context.t('auto.map'),
                          borderColor: zinc300,
                          onTap: onSeeMap,
                        ),
                      ),
                    if (onSeeMap != null && onBackToSubjects != null)
                      const SizedBox(width: 8),
                    if (onBackToSubjects != null)
                      Expanded(
                        child: _OutlineAction(
                          label:
                              isArabic ? 'المواد' : context.t('auto.subjects'),
                          borderColor: zinc300,
                          onTap: onBackToSubjects,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),
                Center(
                  child: Text(
                    lessonTitle,
                    style: TextStyle(fontSize: 12, color: zinc500),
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
    return DbButton(
      label: label,
      icon: icon,
      size: DbButtonSize.lg,
      expand: true,
      onPressed: onTap,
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
    final c = DbColors.of(context);
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: iconColor ?? c.textMuted),
          const SizedBox(width: DbSpace.x2),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DbType.button.copyWith(
              fontSize: 14,
              color: textColor ?? c.text,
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
          backgroundColor: background ?? c.surface,
          side: BorderSide(color: borderColor, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: DbRadius.rLg),
        ),
        child: child,
      ),
    );
  }
}
