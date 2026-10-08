import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/lesson.dart';
import '../../models/story.dart';
import '../media/story_cover.dart';
import '../../core/i18n/l10n.dart';

/// Ported from React's LessonNode + UnitSection in CourseDetail.jsx.
///
/// Winding path — offsets `[0, 40, 0, -40]` cycle. Each node is a 72px
/// circle with a 5px dark bottom edge (Tailwind's `border-b-[5px]`) giving
/// the "raised button" look. Current node sits darker with a bouncing
/// START bubble above it, plus an XP hint below.
const _emerald500 = Color(0xFF10B981);
const _emerald600 = Color(0xFF059669);
const _emerald700 = Color(0xFF047857);
const _emerald800 = Color(0xFF065F46);
const _zinc200 = Color(0xFFE4E4E7);
const _zinc300 = Color(0xFFD4D4D8);
const _zinc400 = Color(0xFFA1A1AA);
const _zinc600 = Color(0xFF52525B);

/// One full unit — banner + winding lesson list. Matches React's
/// `UnitSection` structure: emerald banner with UNIT N / X/Y / title /
/// description / progress bar, then the offset path of LessonNodes.
class CourseUnitSection extends StatelessWidget {
  const CourseUnitSection({
    super.key,
    required this.unitTitle,
    this.unitTitleTarget,
    this.unitDescription,
    required this.unitIndex,
    required this.lessons,
    required this.isCompleted,
    required this.onLessonTap,
    this.locked = false,
    this.stories = const [],
    this.onStoryTap,
  });

  /// This unit's story (or stories) — shown under the lesson path, like the
  /// story column in the web app's course page.
  final List<Story> stories;
  final void Function(Story story)? onStoryTap;

  final String unitTitle;
  final String? unitTitleTarget;
  final String? unitDescription;
  final int unitIndex;         // 1-based, shown as "UNIT {n}"
  final List<Lesson> lessons;
  final bool Function(String lessonId) isCompleted;
  final void Function(Lesson lesson) onLessonTap;

  /// True when a prior unit isn't fully complete yet — Duolingo-style
  /// progression gating: units unlock in order, not lesson-by-lesson
  /// across the whole course. No lesson in this unit is reachable while
  /// it's locked, including what would otherwise be the "current" one.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final completedCount = lessons.where((l) => isCompleted(l.id)).length;
    final total = lessons.length;

    // React: currentIdx = lessons.findIndex(l => !l.completed)
    // — but never while the unit itself is locked, or its first lesson
    // would show as the reachable "current" node before the prior unit
    // is even done.
    final currentIdx =
        locked ? -1 : lessons.indexWhere((l) => !isCompleted(l.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Unit banner ─────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: locked ? _zinc300 : _emerald600,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (locked) ...[
                          const Icon(LucideIcons.lock,
                              size: 12, color: _zinc600),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          '${context.t('course.unitLabel')} \u2066$unitIndex\u2069',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.65,
                            fontWeight: FontWeight.w700,
                            color: locked ? _zinc600 : const Color(0xCCFFFFFF),
                          ),
                        ),
                        const Spacer(),
                        if (total > 0)
                          Text(
                            '$completedCount / $total',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: locked ? _zinc600 : const Color(0xCCFFFFFF),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\u2068$unitTitle\u2069',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        height: 1.2,
                        color: locked ? _zinc600 : Colors.white,
                      ),
                    ),
                    if (unitTitleTarget != null && unitTitleTarget!.isNotEmpty && unitTitleTarget != unitTitle) ...[
                      const SizedBox(height: 4),
                      Text('\u2068${unitTitleTarget!}\u2069',
                        style: TextStyle(fontSize: 12, color: locked ? _zinc600 : const Color(0xCCFFFFFF))),
                    ],
                    if (unitDescription != null &&
                        unitDescription!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '\u2068${unitDescription!}\u2069',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: locked ? _zinc600 : const Color(0xE6FFFFFF),
                        ),
                      ),
                    ],
                    if (total > 0) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 6,
                          color: locked ? _zinc400 : const Color(0x33FFFFFF),
                          child: FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: total > 0 ? completedCount / total : 0,
                            child: Container(
                                color: locked ? _zinc600 : Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 32),

        // ── Winding path ────────────────────────────────────────
        if (lessons.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                context.t('auto.no_lessons_yet'),
                style: const TextStyle(color: _zinc400, fontSize: 14),
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < lessons.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _LessonNode(
                    lesson: lessons[i],
                    index: i,
                    isCurrent: i == currentIdx,
                    isLast: i == lessons.length - 1,
                    completed: isCompleted(lessons[i].id),
                    onTap: () => onLessonTap(lessons[i]),
                  ),
                ),
            ],
          ),

        // ── This unit's story ───────────────────────────────────
        if (stories.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(LucideIcons.bookOpen, size: 15, color: _emerald700),
                      const SizedBox(width: 6),
                      Text(
                        _tr(context, 'stories.unitStory', 'This unit’s story', 'قصة هذه الوحدة'),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _emerald700),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    for (final story in stories)
                      UnitStoryCard(
                        story: story,
                        onTap: story.available && onStoryTap != null ? () => onStoryTap!(story) : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "This unit's story" heading + story cards (also used under the Languages path).
class UnitStoriesBlock extends StatelessWidget {
  const UnitStoriesBlock({super.key, required this.stories, this.onStoryTap});
  final List<Story> stories;
  final void Function(Story story)? onStoryTap;

  @override
  Widget build(BuildContext context) {
    if (stories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(LucideIcons.bookOpen, size: 15, color: _emerald700),
                const SizedBox(width: 6),
                Text(
                  _tr(context, 'stories.unitStory', 'This unit’s story', 'قصة هذه الوحدة'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _emerald700),
                ),
              ]),
              const SizedBox(height: 8),
              for (final story in stories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: UnitStoryCard(
                    story: story,
                    onTap: story.available && onStoryTap != null ? () => onStoryTap!(story) : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _tr(BuildContext context, String key, String en, String ar) {
  final v = context.t(key);
  if (v != key) return v;
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

/// Story card shown inside a unit: cover, title, and a locked / read / read-again action.
class UnitStoryCard extends StatelessWidget {
  const UnitStoryCard({super.key, required this.story, this.onTap});
  final Story story;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final locked = !story.available;
    final action = locked
        ? _tr(context, 'stories.unlock', 'Finish earlier units', 'أكمل الوحدات السابقة')
        : story.completed
            ? _tr(context, 'stories.readAgain', 'Read again', 'اقرأ مجددًا')
            : _tr(context, 'stories.read', 'Read the story', 'اقرأ القصة');
    return Opacity(
      opacity: locked ? 0.6 : 1,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _zinc200, width: 1.5),
            ),
            child: Row(children: [
              StoryCover(imageUrl: story.imageUrl, imageIndex: story.imageIndex, scene: story.scene, unitId: story.unitId, width: 64, height: 64, radius: BorderRadius.circular(12)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('\u2068${story.titleFor(ar)}\u2069',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF18181B))),
                  if (ar && (story.titleAr ?? '').isNotEmpty && story.title.isNotEmpty)
                    Text(story.title, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 12, color: _zinc400)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(locked ? LucideIcons.lock : story.completed ? LucideIcons.check : LucideIcons.bookOpen, size: 14, color: _emerald700),
                    const SizedBox(width: 5),
                    Flexible(child: Text(action, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _emerald700))),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  One node — matches React's <LessonNode> shape 1:1
// ═══════════════════════════════════════════════════════════════════
class _LessonNode extends StatelessWidget {
  const _LessonNode({
    required this.lesson,
    required this.index,
    required this.isCurrent,
    required this.isLast,
    required this.completed,
    required this.onTap,
  });

  final Lesson lesson;
  final int index;
  final bool isCurrent;
  final bool isLast;
  final bool completed;
  final VoidCallback onTap;

  static const _offsets = <double>[0, 40, 0, -40];

  @override
  Widget build(BuildContext context) {
    final offset = _offsets[index % 4];
    final locked = !completed && !isCurrent;

    // Matches React's colour logic exactly.
    final Color bg = completed
        ? _emerald500
        : isCurrent
            ? _emerald600
            : _zinc200;
    final Color bottomEdge = completed
        ? _emerald700
        : isCurrent
            ? _emerald800
            : _zinc300;
    final Color iconColor = locked ? _zinc400 : Colors.white;

    final IconData iconData = completed
        ? LucideIcons.check
        : isLast
            ? LucideIcons.crown
            : LucideIcons.star;

    return Transform.translate(
      offset: Offset(offset, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── START bubble for the current node ───────────────
          if (isCurrent)
            _StartBubble(label: context.t('auto.start')),

          // ── The raised circular button ──────────────────────
          // Tailwind's `border-b-[5px]` gives a flat darker edge on the
          // bottom of the circle. Flutter emulation: a stack with a
          // darker circle offset down 5px peeking out from behind the
          // main circle.
          SizedBox(
            width: 72,
            height: 77,
            child: Stack(
              children: [
                Positioned(
                  top: 5,
                  left: 0,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: bottomEdge,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: GestureDetector(
                    onTap: locked ? null : onTap,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        iconData,
                        size: 30,
                        color: iconColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Lesson title ────────────────────────────────────
          const SizedBox(height: 8),
          SizedBox(
            width: 130,
            child: Text(
              '\u2068${lesson.title}\u2069',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: locked ? _zinc400 : _zinc600,
                height: 1.35,
              ),
            ),
          ),

          if (lesson.titleTarget != null && lesson.titleTarget!.isNotEmpty && lesson.titleTarget != lesson.title)
            SizedBox(width: 150, child: Text('\u2068${lesson.titleTarget!}\u2069',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: _zinc600))),

          // ── XP hint for the current lesson ──────────────────
          if (isCurrent && lesson.xpReward > 0) ...[
            const SizedBox(height: 2),
            Text(
              '\u2066+${lesson.xpReward}\u2069 ${context.t('game.xp')}',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _emerald600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  START bubble — bouncing chevron pointer above the current node
// ═══════════════════════════════════════════════════════════════════
class _StartBubble extends StatefulWidget {
  const _StartBubble({required this.label});
  final String label;

  @override
  State<_StartBubble> createState() => _StartBubbleState();
}

class _StartBubbleState extends State<_StartBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          // Tailwind's animate-bounce lifts 25% and back.
          final dy = -8 * Curves.easeOut.transform(_ctrl.value);
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFA7F3D0), width: 2),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                widget.label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: _emerald700,
                ),
              ),
            ),
            // The little pointer triangle below the bubble.
            Positioned(
              bottom: -5,
              child: Transform.rotate(
                angle: 0.785398, // 45°
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right: BorderSide(color: Color(0xFFA7F3D0), width: 2),
                      bottom: BorderSide(color: Color(0xFFA7F3D0), width: 2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
