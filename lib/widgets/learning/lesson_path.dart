import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../media/learning_media_artwork.dart';

import '../../models/lesson.dart';
import '../../models/story.dart';
import 'story_cover_tile.dart';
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
    this.unitId,
    this.unitIllustrationUrl,
    this.currentLessonKey,
    this.focusLessonId,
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
  final String? unitId;
  final String? unitIllustrationUrl;
  final GlobalKey? currentLessonKey;
  final String? focusLessonId;
  final int unitIndex; // 1-based, shown as "UNIT {n}"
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
    final firstUnfinished = lessons.indexWhere((l) => !isCompleted(l.id));
    final currentIdx = locked ? -1 : firstUnfinished;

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
                clipBehavior: Clip.antiAlias,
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
                    if (unitIllustrationUrl != null &&
                        unitIllustrationUrl!.isNotEmpty)
                      LearningMediaSvg(
                        url: unitIllustrationUrl,
                        width: double.infinity,
                        height: 140,
                      ),
                    Padding(
                      padding: const EdgeInsets.all(20),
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
                              Flexible(
                                child: Text(
                                  '${context.t('course.unitLabel')} \u2066$unitIndex\u2069',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.65,
                                    fontWeight: FontWeight.w700,
                                    color: locked
                                        ? _zinc600
                                        : const Color(0xCCFFFFFF),
                                  ),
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
                                    color: locked
                                        ? _zinc600
                                        : const Color(0xCCFFFFFF),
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
                          if (unitTitleTarget != null &&
                              unitTitleTarget!.isNotEmpty &&
                              unitTitleTarget != unitTitle) ...[
                            const SizedBox(height: 4),
                            Text('\u2068${unitTitleTarget!}\u2069',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: locked
                                        ? _zinc600
                                        : const Color(0xCCFFFFFF))),
                          ],
                          if (unitDescription != null &&
                              unitDescription!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              '\u2068${unitDescription!}\u2069',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color:
                                    locked ? _zinc600 : const Color(0xE6FFFFFF),
                              ),
                            ),
                          ],
                          if (!locked &&
                              unitId != null &&
                              unitId!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                  context, '/guidebook', arguments: {
                                'unitId': unitId,
                                'unitTitle': unitTitle
                              }),
                              icon: const Icon(LucideIcons.bookOpen, size: 14),
                              label: Text(_tr(context, 'auto.unit_guidebook',
                                  'Unit guidebook', 'دليل الوحدة')),
                              style: TextButton.styleFrom(
                                foregroundColor: _emerald800,
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                            ),
                          ],
                          if (total > 0) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                height: 6,
                                color:
                                    locked ? _zinc400 : const Color(0x33FFFFFF),
                                child: FractionallySizedBox(
                                  alignment: AlignmentDirectional.centerStart,
                                  widthFactor:
                                      total > 0 ? completedCount / total : 0,
                                  child: Container(
                                      color: locked ? _zinc600 : Colors.white),
                                ),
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
          ),
        ),

        // React .course-unit-lessons uses mt-12 (48px), leaving space
        // for the absolutely positioned START label above current node.
        const SizedBox(height: 48),

        // ── React CourseDetail.jsx lesson path ──────────────────
        // 72px flat emerald/gray nodes, 5px solid bottom edge, 40px
        // winding offsets; no 3D images, gloss, or dotted connections.
        if (lessons.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(context.t('auto.no_lessons_yet'),
                  style: const TextStyle(color: _zinc400, fontSize: 14)),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < lessons.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: CourseLessonPathNode(
                    key: lessons[i].id == focusLessonId
                        ? currentLessonKey
                        : null,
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
                      const Icon(LucideIcons.bookOpen,
                          size: 15, color: _emerald700),
                      const SizedBox(width: 6),
                      Text(
                        _tr(context, 'stories.unitStory', 'This unit’s story',
                            'قصة هذه الوحدة'),
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _emerald700),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    for (final story in stories)
                      _UnitStoryCard(
                        story: story,
                        onTap: story.available && onStoryTap != null
                            ? () => onStoryTap!(story)
                            : null,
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

String _tr(BuildContext context, String key, String en, String ar) {
  final v = context.t(key);
  if (v != key) return v;
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

/// Story card shown inside a unit: cover, title, and a locked / read / read-again action.
class _UnitStoryCard extends StatelessWidget {
  const _UnitStoryCard({required this.story, this.onTap});
  final Story story;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final locked = !story.available;
    final action = locked
        ? _tr(context, 'stories.unlock', 'Finish earlier units',
            'أكمل الوحدات السابقة')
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
              StoryCoverTile(
                  src: story.imageUrl,
                  imageIndex: story.imageIndex,
                  width: 64,
                  height: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('\u2068${story.titleFor(ar)}\u2069',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF18181B))),
                      if (ar &&
                          (story.titleAr ?? '').isNotEmpty &&
                          story.title.isNotEmpty)
                        Text(story.title,
                            textDirection: TextDirection.ltr,
                            style:
                                const TextStyle(fontSize: 12, color: _zinc400)),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(
                          locked
                              ? LucideIcons.lock
                              : story.completed
                                  ? LucideIcons.check
                                  : LucideIcons.bookOpen,
                          size: 14,
                          color: _emerald700,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                            child: Text(action,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _emerald700))),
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
// React CourseDetail.jsx <LessonNode> visual equivalent.
// A single flat 72px button with a darker 5px bottom edge. Icons are
// Lucide vectors (no Erydu 3D assets); progression logic is unchanged.
// ═══════════════════════════════════════════════════════════════════
class CourseLessonPathNode extends StatelessWidget {
  const CourseLessonPathNode({
    super.key,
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

  static const offsets = <double>[0, 40, 0, -40];

  @override
  Widget build(BuildContext context) {
    final locked = !completed && !isCurrent;
    final bg = completed
        ? _emerald500
        : isCurrent
            ? _emerald600
            : _zinc200;
    final edge = completed
        ? _emerald700
        : isCurrent
            ? _emerald800
            : _zinc300;
    final iconColor = locked ? _zinc400 : Colors.white;
    final icon = completed
        ? LucideIcons.check
        : isLast
            ? LucideIcons.crown
            : LucideIcons.star;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = locked
        ? (dark ? const Color(0xFF919BA6) : _zinc400)
        : (dark ? const Color(0xFFD4D4D8) : _zinc600);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Transform.translate(
      offset: Offset((rtl ? -1 : 1) * offsets[index % 4], 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Reserve just enough air for START not to cover the title of
          // the preceding lesson; retain React's bubble and button style.
          if (isCurrent) const SizedBox(height: 32),
          // React positions START at -top-10 so it does not change
          // the spacing of this or any other node.
          Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              if (isCurrent)
                Positioned(
                  top: -40,
                  child: _StartBubble(label: context.t('auto.start')),
                ),
              Semantics(
                label: '\u2068${lesson.title}\u2069',
                button: true,
                enabled: !locked,
                selected: isCurrent,
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: locked ? null : onTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 72,
                      height: 77,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Positioned(
                            top: 5,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: edge,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 72,
                              height: 72,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: bg,
                                shape: BoxShape.circle,
                              ),
                              child: isCurrent && !isLast
                                  ? const CustomPaint(
                                      size: Size(30, 30),
                                      painter: _FilledReactStarPainter(),
                                    )
                                  : Icon(icon, size: 30, color: iconColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 130,
            child: Text(
              '\u2068${lesson.title}\u2069',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.35,
                color: labelColor,
              ),
            ),
          ),
          if (lesson.titleTarget != null &&
              lesson.titleTarget!.isNotEmpty &&
              lesson.titleTarget != lesson.title) ...[
            const SizedBox(height: 2),
            SizedBox(
              width: 150,
              child: Text(
                '\u2068${lesson.titleTarget!}\u2069',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: labelColor),
              ),
            ),
          ],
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

// Web uses a filled white Lucide star on the current lesson. This small
// flat vector reproduces it without any 3D artwork or image downloads.
class _FilledReactStarPainter extends CustomPainter {
  const _FilledReactStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = math.min(center.dx, center.dy) * .90;
    final inner = outer * .44;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? outer : inner;
      final x = center.dx + math.cos(a) * r;
      final y = center.dy + math.sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _FilledReactStarPainter oldDelegate) => false;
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
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect iOS/Android accessibility preference for reduced motion.
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
      _ctrl.value = 0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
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
