import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/legal_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/db/db.dart';

/// Renders a single legal / content page from /legal/pages/:slug.
/// Content is Markdown — same source the web MarkdownPreview renders.
class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key, required this.slug});
  final String slug;

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  LegalPage? _page;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final p = await context.read<LegalProvider>().fetchPage(widget.slug);
    if (!mounted) return;
    setState(() {
      _page = p;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(_page?.title(lang) ?? context.t('common.loading')),
        backgroundColor: c.surface,
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: Column(
                  children: [
                    DbSkeletonBox(height: 32, radius: DbRadius.md),
                    SizedBox(height: DbSpace.x3),
                    DbSkeletonBox(height: 16, radius: DbRadius.sm),
                    SizedBox(height: DbSpace.x2),
                    DbSkeletonBox(height: 16, radius: DbRadius.sm),
                  ],
                ),
              )
            : _page == null
                ? DbEmptyState(
                    key: const ValueKey('error'),
                    icon: LucideIcons.fileQuestion,
                    title: context.t('auto.page_not_found'),
                    body: context.t('auto.we_couldnt_find_that_page'),
                    actionLabel: context.t('common.retry'),
                    onAction: _load,
                  )
                : SingleChildScrollView(
                    key: const ValueKey('loaded'),
                    padding: const EdgeInsets.fromLTRB(
                        DbSpace.x5, DbSpace.x5, DbSpace.x5, DbSpace.x10),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_page!.updatedAt != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: DbSpace.x3),
                                child: Text(
                                  context.t('ui.last_updated', {'v0': (_fmtDate(_page!.updatedAt!)).toString()}),
                                  style: DbType.caption.copyWith(color: c.textMuted),
                                ),
                              ),
                            MarkdownBody(
                              data: _page!.body(lang),
                              styleSheet: _markdownStyle(c),
                              selectable: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
      ),
    );
  }

  MarkdownStyleSheet _markdownStyle(DbColors c) {
    return MarkdownStyleSheet(
      p: DbType.body.copyWith(color: c.text, height: 1.55),
      h1: DbType.display.copyWith(color: c.text, fontWeight: FontWeight.w700),
      h2: DbType.heading.copyWith(color: c.text),
      h3: DbType.titleLg.copyWith(color: c.text),
      h4: DbType.title.copyWith(color: c.text),
      a: DbType.body.copyWith(color: c.primary, decoration: TextDecoration.underline),
      code: DbType.caption.copyWith(color: c.text, backgroundColor: c.surfaceAlt),
      blockquote: DbType.body.copyWith(color: c.textMuted),
      blockquoteDecoration: BoxDecoration(
        color: c.surfaceAlt,
        border: Border(left: BorderSide(color: c.primary, width: 3)),
      ),
      listBullet: DbType.body.copyWith(color: c.text),
      strong: const TextStyle(fontWeight: FontWeight.w700),
      em: const TextStyle(fontStyle: FontStyle.italic),
    );
  }
}

String _fmtDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
