import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../providers/learning_provider.dart';
import '../../core/learning/selected_content_course.dart';
import '../../widgets/brand/erydu_icons.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

/// Roleplay scenarios list — mirrors React pages/practice/RoleplayList.jsx.
class RoleplayListScreen extends StatefulWidget {
  const RoleplayListScreen({super.key});
  @override
  State<RoleplayListScreen> createState() => _RoleplayListScreenState();
}

class _RoleplayListScreenState extends State<RoleplayListScreen> {
  bool _loading = true;
  bool _error = false;
  bool _noCourse = false;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = false;
      _noCourse = false;
    });
    try {
      final api = context.read<ApiClient>();
      final learning = context.read<LearningProvider>();
      await learning.loadCourses();
      if (!mounted) return;
      final courseId = selectedContentCourseId(
        learning.courses,
        courseId: learning.learningCourseId,
        learningLanguage: learning.learningLang,
      );
      if (courseId == null) {
        setState(() {
          _noCourse = true;
          _items = [];
          _loading = false;
        });
        return;
      }
      // The already-selected learning course is the ONLY source of scenarios.
      // Explicitly override the persisted header as well as the query: the
      // backend gives x-learning-course higher precedence than course_id.
      // An old course header could otherwise serve the wrong language.
      final r = await api.dio.get(
        '/learning/roleplay/scenarios',
        queryParameters: {'course_id': courseId},
        options: Options(headers: {'x-learning-course': courseId}),
      );
      final raw = r.data;
      List<Map<String, dynamic>> list = const [];
      if (raw is List) {
        list = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else if (raw is Map) {
        for (final k in const ['scenarios', 'items', 'data']) {
          final v = raw[k];
          if (v is List) {
            list = v
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
            break;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('practice.roleplay'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6),
              )
            : RefreshIndicator(
                key: const ValueKey('loaded'),
                onRefresh: _load,
                color: c.primary,
                child: _error
                    ? ListView(
                        children: [
                          const SizedBox(height: DbSpace.x16),
                          DbEmptyState(
                            icon: LucideIcons.wifiOff,
                            title: context.t('ui.couldn_t_load_scenarios'),
                            body: context.t('auto.check_your_connection_and_try_again'),
                            actionLabel: context.t('common.retry'),
                            onAction: _load,
                          ),
                        ],
                      )
                    : _items.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: DbSpace.x16),
                              DbEmptyState(
                                icon: LucideIcons.messagesSquare,
                                title: _noCourse
                                    ? (Localizations.localeOf(context)
                                                .languageCode ==
                                            'ar'
                                        ? 'لا توجد دورة تعلم محددة'
                                        : 'No learning course selected')
                                    : context.t('auto.no_scenarios_yet'),
                                body: Localizations.localeOf(context)
                                            .languageCode ==
                                        'ar'
                                    ? (_noCourse
                                        ? 'اختر دورتك من قسم التعلّم. ستستخدم المحادثات الدورة نفسها تلقائيًا، دون تغيير لغة التطبيق.'
                                        : 'لم تُنشر محادثات تمثيل الأدوار لهذه الدورة بعد.')
                                    : (_noCourse
                                        ? 'Open Learn to set your course. Roleplay will use it automatically without changing the app language.'
                                        : 'No roleplay scenarios are published for your current course yet.'),
                                actionLabel: _noCourse
                                    ? (Localizations.localeOf(context)
                                                .languageCode ==
                                            'ar'
                                        ? 'افتح التعلّم'
                                        : 'Open Learn')
                                    : null,
                                onAction: _noCourse
                                    ? () =>
                                        Navigator.pushNamed(context, '/learn')
                                    : null,
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                                DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x8),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: DbSpace.x3),
                            itemBuilder: (ctx, i) =>
                                _ScenarioCard(item: _items[i]),
                          ),
              ),
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  const _ScenarioCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    final id = item['id'] ?? item['scenarioId'] ?? item['scenario_id'];
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final title = ((ar ? item['title_ar'] : null) ??
            item['title'] ??
            item['name'] ??
            context.t('auto.scenario'))
        .toString();
    final desc = ((ar ? item['description_ar'] : null) ??
            item['description'] ??
            item['desc'] ??
            '')
        .toString();
    final difficulty = (item['difficulty'] ?? item['level'] ?? '').toString();
    final emoji = (item['emoji'] ?? item['icon'] ?? '🎭').toString();
    final locked = item['locked'] == true;
    final minutes = item['duration'] ?? item['durationMinutes'];

    return DbCard(
      onTap: id == null || locked
          ? null
          : () => Navigator.pushNamed(
                context,
                '/practice/roleplay/chat',
                arguments: {
                  'scenarioId': id,
                  'title': title,
                  'characterName': item['characterName'],
                  'characterAvatar': item['characterAvatar'],
                  'settingDescription': item['settingDescription'],
                },
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.primarySubtle,
                  borderRadius: DbRadius.rMd,
                ),
                alignment: Alignment.center,
                child: EryduBadgeIcon(emoji, size: 22, color: c.primary),
              ),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.title.copyWith(color: c.text),
                    ),
                    if (difficulty.isNotEmpty) ...[
                      const SizedBox(height: DbSpace.x1),
                      DbPill(label: difficulty.toUpperCase(), color: c.primary),
                    ],
                  ],
                ),
              ),
              Icon(locked ? LucideIcons.lock : LucideIcons.chevronRight,
                  color: c.textMuted),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x3),
            Text(
              desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.body.copyWith(color: c.textMuted),
            ),
          ],
          if (minutes != null) ...[
            const SizedBox(height: DbSpace.x2 + 2),
            Row(
              children: [
                Icon(LucideIcons.clock, size: 14, color: c.textFaint),
                const SizedBox(width: DbSpace.x1),
                Text(context.t('ui.min_76b785', {'v0': (minutes).toString()}),
                    style: DbType.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
