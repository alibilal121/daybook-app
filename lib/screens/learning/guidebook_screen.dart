import 'package:daybook_app/core/config/app_config.dart';
import '../../widgets/brand/erydu_icons.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/practice_provider.dart';
import '../../theme/app_theme.dart' show daybookDateLine;
import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

class GuidebookScreen extends StatefulWidget {
  final String unitId;
  final String? unitTitle;

  const GuidebookScreen({
    super.key,
    required this.unitId,
    this.unitTitle,
  });

  @override
  State<GuidebookScreen> createState() => _GuidebookScreenState();
}

class _GuidebookScreenState extends State<GuidebookScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadGuidebook(widget.unitId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final g = pp.guidebookFor(widget.unitId);

            Widget child;
            if (g == null) {
              if (pp.guidebookFailed(widget.unitId)) {
                child = DbEmptyState(
                  key: const ValueKey('error'),
                  icon: LucideIcons.wifiOff,
                  title: "Couldn't load guidebook",
                  body: 'Check your connection and try again.',
                  actionLabel: context.t('common.retry'),
                  onAction: () => context
                      .read<PracticeProvider>()
                      .loadGuidebook(widget.unitId),
                );
              } else {
                child = const Padding(
                  key: ValueKey('loading'),
                  padding: EdgeInsets.all(DbSpace.x4),
                  child: DbListSkeleton(rows: 4, showAvatar: false),
                );
              }
            } else {
              child = LayoutBuilder(
                key: const ValueKey('loaded'),
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? DbSpace.x10 : DbSpace.x6,
                      vertical: wide ? DbSpace.x8 : DbSpace.x6,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 800),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _backButton(c, () => Navigator.pop(context)),
                                const SizedBox(width: DbSpace.x2),
                                Text(context.t('learn.guidebook').toUpperCase(),
                                    style: DbType.label
                                        .copyWith(color: c.textMuted)),
                              ],
                            ),
                            const SizedBox(height: DbSpace.x3),
                            Text(
                                daybookDateLine(Localizations.localeOf(context)
                                        .languageCode ==
                                    'ar'),
                                style:
                                    DbType.label.copyWith(color: c.textMuted)),
                            const SizedBox(height: DbSpace.x2 + 2),
                            Text(
                              widget.unitTitle ?? g.title,
                              style: DbType.heading.copyWith(color: c.text),
                            ),
                            const SizedBox(height: DbSpace.x2),
                            Text(
                              context.t(
                                  'auto.grammar_phrases_and_tips_for_this_unit'),
                              style: DbType.body.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: DbSpace.x8),
                            _GuidebookHero(tips: g.tips),
                            if (_guidebookItems(g.grammarNotes).isNotEmpty) ...[
                              _Section(
                                  icon: LucideIcons.ruler,
                                  title: context.t('learn.grammar'),
                                  color: c.info,
                                  body: g.grammarNotes),
                              const SizedBox(height: DbSpace.x5),
                            ],
                            if (_guidebookItems(g.keyPhrases).isNotEmpty) ...[
                              _Section(
                                  icon: LucideIcons.messageCircle,
                                  title: context.t('learn.keyPhrases'),
                                  color: c.success,
                                  body: g.keyPhrases),
                              const SizedBox(height: DbSpace.x5),
                            ],
                            if (_guidebookItems(g.tips).isNotEmpty) ...[
                              _Section(
                                  icon: LucideIcons.lightbulb,
                                  title: context.t('learn.tips'),
                                  color: c.warning,
                                  body: g.tips),
                            ],
                            if (_guidebookItems(g.grammarNotes).isEmpty &&
                                _guidebookItems(g.keyPhrases).isEmpty &&
                                _guidebookItems(g.tips).isEmpty)
                              DbEmptyState(
                                  icon: LucideIcons.bookOpen,
                                  title: context.t('auto.no_guidebook_yet')),
                            const SizedBox(height: DbSpace.x8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }

            return AnimatedSwitcher(
              duration: DbMotion.base,
              switchInCurve: DbMotion.easeOut,
              switchOutCurve: DbMotion.easeIn,
              child: child,
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final dynamic body;

  const _Section({
    required this.icon,
    required this.title,
    required this.color,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DbSpace.x5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: DbRadius.rXl,
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EryduSymbol(icon: icon, size: 32, color: color),
              const SizedBox(width: DbSpace.x2 + 2),
              Text(title,
                  style: DbType.titleLg.copyWith(color: color, fontSize: 18)),
            ],
          ),
          const SizedBox(height: DbSpace.x3 + 2),
          for (final item in _guidebookItems(body).where(
              (item) => item is! Map || item['type'] != 'unit-cover')) ...[
            _GuidebookEntry(item: item, accent: color),
            const SizedBox(height: DbSpace.x3),
          ],
        ],
      ),
    );
  }
}

/// Accept the live API's arrays, JSON encoded arrays, and older plain text.
List<dynamic> _guidebookItems(dynamic value) {
  if (value == null) return const [];
  if (value is String) {
    if (value.trim().isEmpty) return const [];
    try {
      final parsed = jsonDecode(value);
      if (parsed is List) return parsed;
      if (parsed is Map) return [parsed];
      if (parsed is String) return [parsed];
    } catch (_) {}
    return [value];
  }
  if (value is List) return value;
  if (value is Map) return [value];
  return [value.toString()];
}

class _GuidebookEntry extends StatelessWidget {
  const _GuidebookEntry({required this.item, required this.accent});
  final dynamic item;
  final Color accent;

  String _text(dynamic value) => value == null ? '' : value.toString().trim();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (item is! Map) {
      return Text(_text(item),
          style: DbType.bodyLg.copyWith(color: c.text, height: 1.45));
    }
    final data = Map<String, dynamic>.from(item as Map);
    final title = _text(data['title'] ?? data['phrase'] ?? data['target']);
    final rule = _text(data['rule'] ??
        data['description'] ??
        data['meaning'] ??
        data['explanation']);
    final mistake = _text(data['common_mistake'] ?? data['commonMistake']);
    final translation = _text(data['translation']);
    final examples = _guidebookItems(data['examples']);
    final tip = _text(data['tip'] ?? data['text'] ?? data['content']);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DbSpace.x4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: DbRadius.rLg,
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_text(data['image_url'])
            .startsWith('${AppConfig.apiOrigin}/media/learning/')) ...[
          Center(
              child: Image.network(_text(data['image_url']),
                  width: 112,
                  height: 112,
                  fit: BoxFit.contain,
                  semanticLabel: _text(data['image_alt']),
                  errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          const SizedBox(height: DbSpace.x3),
        ],
        if (title.isNotEmpty) ...[
          Text(title,
              style: DbType.titleLg.copyWith(color: c.text, fontSize: 17)),
          const SizedBox(height: DbSpace.x2),
        ],
        if (rule.isNotEmpty) ...[
          Text(rule, style: DbType.body.copyWith(color: c.text, height: 1.5)),
          const SizedBox(height: DbSpace.x3),
        ],
        if (translation.isNotEmpty)
          Text(translation, style: DbType.body.copyWith(color: c.textMuted)),
        for (final example in examples) ...[
          const SizedBox(height: DbSpace.x2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(DbSpace.x3),
            decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.07),
                borderRadius: DbRadius.rMd),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  example is Map
                      ? _text(example['target'] ??
                          example['text'] ??
                          example['phrase'])
                      : _text(example),
                  style: DbType.body
                      .copyWith(color: c.text, fontWeight: FontWeight.w700)),
              if (example is Map && _text(example['translation']).isNotEmpty)
                Text(_text(example['translation']),
                    style: DbType.caption.copyWith(color: c.textMuted)),
            ]),
          ),
        ],
        if (mistake.isNotEmpty) ...[
          const SizedBox(height: DbSpace.x3),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(LucideIcons.alertCircle, color: c.warning, size: 18),
            const SizedBox(width: DbSpace.x2),
            Expanded(
                child: Text(mistake,
                    style: DbType.body.copyWith(color: c.text, height: 1.4))),
          ]),
        ],
        if (tip.isNotEmpty && rule.isEmpty)
          Text(tip, style: DbType.body.copyWith(color: c.text, height: 1.4)),
      ]),
    );
  }
}

Widget _backButton(DbColors c, VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: DbRadius.rMd,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: DbRadius.rMd,
          border: Border.all(color: c.border, width: 2),
        ),
        child: Icon(LucideIcons.arrowLeft, color: c.text, size: 22),
      ),
    ),
  );
}

class _GuidebookHero extends StatelessWidget {
  const _GuidebookHero({required this.tips});
  final dynamic tips;
  @override
  Widget build(BuildContext context) {
    final covers = _guidebookItems(tips)
        .where((item) => item is Map && item['type'] == 'unit-cover');
    if (covers.isEmpty) return const SizedBox.shrink();
    final cover = covers.first as Map;
    final url = cover['image_url']?.toString() ?? '';
    if (!url.startsWith('${AppConfig.apiOrigin}/media/learning/')) {
      return const SizedBox.shrink();
    }
    return Padding(
        padding: const EdgeInsets.only(bottom: DbSpace.x5),
        child: Center(
            child: Image.network(url,
                width: 112,
                height: 112,
                fit: BoxFit.contain,
                semanticLabel: cover['image_alt']?.toString(),
                errorBuilder: (_, __, ___) => const SizedBox.shrink())));
  }
}
