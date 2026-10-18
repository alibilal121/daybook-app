import 'dart:convert';

/// All School-track models in one file for easy navigation.
/// Every model has a fromJson that is null-safe.

class SchoolGrade {
  final String id;
  final String code;
  final String name;
  final int rankOrder;
  final bool isExamYear;
  SchoolGrade(
      {required this.id,
      required this.code,
      required this.name,
      required this.rankOrder,
      required this.isExamYear});
  factory SchoolGrade.fromJson(Map<String, dynamic> j) => SchoolGrade(
        id: j['id'] as String,
        code: j['code'] as String? ?? '',
        name: j['name'] as String? ?? j['code'] as String? ?? '',
        rankOrder: (j['rank_order'] as num?)?.toInt() ?? 0,
        isExamYear: j['is_exam_year'] == 1 || j['is_exam_year'] == true,
      );
}

class SchoolSubject {
  final String id;
  final String code;
  final String name;
  final String? color;
  final int lessonCount;
  SchoolSubject(
      {required this.id,
      required this.code,
      required this.name,
      this.color,
      this.lessonCount = 0});
  factory SchoolSubject.fromJson(Map<String, dynamic> j) => SchoolSubject(
        id: j['id'] as String,
        code: j['code'] as String? ?? '',
        name: j['name'] as String? ?? j['code'] as String? ?? '',
        color: j['color'] as String?,
        lessonCount: (j['lesson_count'] as num?)?.toInt() ?? 0,
      );
}

class SchoolLesson {
  final String id;
  final String code;
  final String title;
  final String? summary;
  final int estimatedMinutes;
  final int itemCount;
  final int blockCount;
  final int exerciseBlockCount;
  final int answeredCount;
  final String progressStatus;
  final double progressPct;
  final bool hasCustomLayout;
  final DateTime? lastAnsweredAt;

  SchoolLesson({
    required this.id,
    required this.code,
    required this.title,
    this.summary,
    required this.estimatedMinutes,
    required this.itemCount,
    this.blockCount = 0,
    this.exerciseBlockCount = 0,
    this.answeredCount = 0,
    this.progressStatus = 'new',
    this.progressPct = 0,
    this.hasCustomLayout = false,
    this.lastAnsweredAt,
  });

  factory SchoolLesson.fromJson(Map<String, dynamic> j) => SchoolLesson(
        id: j['id'] as String,
        code: j['code'] as String? ?? '',
        title: j['title'] as String? ?? j['code'] as String? ?? '',
        summary: j['summary'] as String?,
        estimatedMinutes: (j['estimated_minutes'] as num?)?.toInt() ?? 10,
        itemCount: (j['item_count'] as num?)?.toInt() ?? 0,
        blockCount: (j['block_count'] as num?)?.toInt() ?? 0,
        exerciseBlockCount: (j['exercise_block_count'] as num?)?.toInt() ?? 0,
        answeredCount: (j['answered_count'] as num?)?.toInt() ?? 0,
        progressStatus: j['progress_status'] as String? ?? 'new',
        progressPct: (j['progress_pct'] as num?)?.toDouble() ?? 0,
        hasCustomLayout: j['has_custom_layout'] == true ||
            j['has_custom_layout'] == 1 ||
            j['has_custom_layout'] == '1',
        lastAnsweredAt: j['last_answered_at'] != null
            ? DateTime.tryParse(j['last_answered_at'].toString())
            : null,
      );
}

class SchoolUnit {
  final String id;
  final String code;
  final String title;
  final List<SchoolLesson> lessons;
  final int lessonCount;
  final int doneCount;
  final int inProgressCount;
  final double unitProgress;

  SchoolUnit({
    required this.id,
    required this.code,
    required this.title,
    required this.lessons,
    this.lessonCount = 0,
    this.doneCount = 0,
    this.inProgressCount = 0,
    this.unitProgress = 0,
  });

  factory SchoolUnit.fromJson(Map<String, dynamic> j) {
    final lessons = ((j['lessons'] as List?) ?? [])
        .map((x) => SchoolLesson.fromJson(x as Map<String, dynamic>))
        .toList();
    return SchoolUnit(
      id: j['id'] as String,
      code: j['code'] as String? ?? '',
      title: j['title'] as String? ?? j['code'] as String? ?? '',
      lessons: lessons,
      lessonCount: (j['lesson_count'] as num?)?.toInt() ?? lessons.length,
      doneCount: (j['done_count'] as num?)?.toInt() ?? 0,
      inProgressCount: (j['in_progress_count'] as num?)?.toInt() ?? 0,
      unitProgress: (j['unit_progress'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SchoolTerm {
  final String id;
  final String name;
  final List<SchoolUnit> units;
  SchoolTerm({required this.id, required this.name, required this.units});
  factory SchoolTerm.fromJson(Map<String, dynamic> j) {
    final units = ((j['units'] as List?) ?? [])
        .map((x) => SchoolUnit.fromJson(x as Map<String, dynamic>))
        .toList();
    // Lessons attached straight to the term, no unit in between (e.g. G1
    // Islamic Education) — the API returns them separately as
    // `direct_lessons`, so fold them in as a synthetic unit-less bucket.
    final direct = ((j['direct_lessons'] as List?) ?? [])
        .map((x) => SchoolLesson.fromJson(x as Map<String, dynamic>))
        .toList();
    if (direct.isNotEmpty) {
      units.insert(
          0,
          SchoolUnit(
            id: '${j['id']}-direct',
            code: '',
            title: '',
            lessons: direct,
          ));
    }
    return SchoolTerm(
      id: j['id'] as String,
      name: j['name'] as String? ?? j['code'] as String? ?? '',
      units: units,
    );
  }
}

class SchoolItem {
  final String id;
  final String templateCode;
  final String templateName;
  final double difficulty;
  final Map<String, dynamic> payload;
  SchoolItem(
      {required this.id,
      required this.templateCode,
      required this.templateName,
      required this.difficulty,
      required this.payload});
  factory SchoolItem.fromJson(Map<String, dynamic> j) => SchoolItem(
        id: j['id'] as String,
        templateCode: j['template_code'] as String? ?? '',
        templateName: j['template_name'] as String? ?? '',
        difficulty: (j['difficulty'] as num?)?.toDouble() ?? 1.5,
        payload: Map<String, dynamic>.from((j['payload'] as Map?) ?? {}),
      );
}

class SchoolBlock {
  final String id;
  final String type;
  final Map<String, dynamic> props;
  SchoolBlock({required this.id, required this.type, required this.props});
  factory SchoolBlock.fromJson(Map<String, dynamic> j) => SchoolBlock(
        id: j['id']?.toString() ?? '',
        type: j['type']?.toString() ?? '',
        // BlockNote keeps text spans beside props. Both native renderers and the
        // local WebView consume props, so carry the authored content into that
        // payload without flattening spans or mutating the API response.
        props: {
          ...Map<String, dynamic>.from((j['props'] as Map?) ?? {}),
          if (j['content'] != null) 'content': j['content'],
        },
      );
}

/// The authored HTML/CSS frame for a custom-layout lesson.
class LessonLayout {
  final String html;
  final String css;
  const LessonLayout({required this.html, required this.css});

  factory LessonLayout.fromJson(Map<String, dynamic> j) => LessonLayout(
        html: (j['html'] ?? '').toString(),
        css: (j['css'] ?? '').toString(),
      );
}

class SchoolLessonDetail {
  final String id;
  final String title;
  final String? summary;
  final bool notPublished;
  final List<SchoolItem> items;
  final List<SchoolBlock> blocks;
  final LessonLayout? layout;
  final Map<String, dynamic>? physicsBook;
  SchoolLessonDetail(
      {required this.id,
      required this.title,
      this.summary,
      required this.notPublished,
      required this.items,
      required this.blocks,
      this.layout,
      this.physicsBook});
  bool get hasBlocks => blocks.isNotEmpty;
  bool get hasLayout => layout != null && layout!.html.isNotEmpty;
  factory SchoolLessonDetail.fromJson(Map<String, dynamic> j) {
    // Backend has shipped both shapes over time:
    //   content_json_published (curated) and content_json (raw).
    // Prefer published, fall back to raw.
    final dynamic raw = j['content_json_published'] ?? j['content_json'];
    Map<String, dynamic>? content;
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) content = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    } else if (raw is Map) {
      content = Map<String, dynamic>.from(raw);
    }
    final blocks = ((content?['blocks'] as List?) ?? [])
        .map((x) => SchoolBlock.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList();

    // Title: accept 'title', then locale-specific fallbacks.
    final title =
        (j['title'] ?? j['title_en'] ?? j['title_ar'] ?? j['title_ku'] ?? '')
            .toString();

    // Summary: same pattern.
    final summary = (j['summary'] ??
        j['summary_en'] ??
        j['summary_ar'] ??
        j['summary_ku']) as String?;

    // Published: accept not_published OR status-based shape.
    final status = j['status']?.toString();
    // A published preview is not a playable lesson. The server blocks
    // completion until its real content is ready.
    final isPlaceholder = content?['is_placeholder'] == true;
    // The server can advertise a published lesson with no published body.
    // Never expose its draft content or present it as a question-only lesson.
    final missingPublishedBody = j.containsKey('content_json_published') &&
        j['content_json_published'] == null &&
        ((j['items'] as List?)?.isEmpty ?? true);
    final notPublished = isPlaceholder ||
        missingPublishedBody ||
        j['not_published'] == true ||
        (status != null && status != 'published' && status != 'active');

    // Layout is optional — only custom-layout lessons have it.
    LessonLayout? layout;
    final layoutRaw = content?['layout'];
    if (layoutRaw is Map) {
      layout = LessonLayout.fromJson(Map<String, dynamic>.from(layoutRaw));
    }

    return SchoolLessonDetail(
      id: (j['id'] ?? '').toString(),
      title: title,
      summary: summary,
      notPublished: notPublished,
      items: ((j['items'] as List?) ?? [])
          .map((x) => SchoolItem.fromJson(Map<String, dynamic>.from(x as Map)))
          .toList(),
      blocks: blocks,
      layout: layout,
      physicsBook: content?['physicsBook'] is Map
          ? Map<String, dynamic>.from(content!['physicsBook'] as Map)
          : null,
    );
  }
}

class SchoolMastery {
  final String skillId;
  final String title;
  final String state;
  final double score;
  final int evidence;
  SchoolMastery(
      {required this.skillId,
      required this.title,
      required this.state,
      required this.score,
      required this.evidence});
  factory SchoolMastery.fromJson(Map<String, dynamic> j) => SchoolMastery(
        skillId: j['skill_id'] as String,
        title: j['title'] as String? ?? j['skill_id'] as String? ?? '',
        state: j['state'] as String? ?? 'learning',
        score: (j['mastery_score'] as num?)?.toDouble() ?? 0,
        evidence: (j['evidence_count'] as num?)?.toInt() ?? 0,
      );
}

class SchoolReviewItem {
  final String skillId;
  final String title;
  final int intervalDays;
  final double ease;
  final double masteryScore;
  SchoolReviewItem(
      {required this.skillId,
      required this.title,
      required this.intervalDays,
      required this.ease,
      required this.masteryScore});
  factory SchoolReviewItem.fromJson(Map<String, dynamic> j) => SchoolReviewItem(
        skillId: j['skill_id'] as String,
        title: j['title'] as String? ?? j['skill_id'] as String? ?? '',
        intervalDays: (j['interval_days'] as num?)?.toInt() ?? 1,
        ease: (j['ease_factor'] as num?)?.toDouble() ?? 2.5,
        masteryScore: (j['mastery_score'] as num?)?.toDouble() ?? 0,
      );
}
