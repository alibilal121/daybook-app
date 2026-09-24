import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';
import 'widgets/book_card.dart';

class TeacherProfileScreen extends StatefulWidget {
  const TeacherProfileScreen({super.key, required this.teacherId});
  final String teacherId;

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  late final MarketplaceApi _api;
  Map<String, dynamic>? _teacher;
  List<Map<String, dynamic>> _books = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    try {
      final t = await _api.getTeacher(widget.teacherId);
      final books = ((t['books'] as List?) ?? [])
          .cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() { _teacher = t; _books = books; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('common.loading'))),
        body: const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6)),
      );
    }
    if (_teacher == null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.t('marketplace.teacher'))),
        body: DbEmptyState(
          icon: LucideIcons.alertCircle,
          title: t.t('common.error'),
          actionLabel: t.t('common.retry'),
          onAction: () {
            setState(() => _loading = true);
            _load();
          },
        ),
      );
    }

    final name = (_teacher!['name'] ?? _teacher!['username'] ?? '').toString();
    final bio = (_teacher!['bio'] ?? '').toString();
    final avatar = MarketplaceApi.absoluteUrl(
        (_teacher!['avatar_url'] ?? _teacher!['avatar']) as String?);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.all(DbSpace.x4),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: c.primarySubtle,
              backgroundImage: avatar.isEmpty ? null : NetworkImage(avatar),
              child: avatar.isEmpty
                  ? Text(name.isNotEmpty ? name[0] : '?',
                      style: DbType.display.copyWith(color: c.primary, fontSize: 32))
                  : null,
            ),
          ),
          const SizedBox(height: DbSpace.x3),
          Center(
            child: Text(name, style: DbType.heading.copyWith(color: c.text, fontSize: 20)),
          ),
          if (bio.isNotEmpty) ...[
            const SizedBox(height: DbSpace.x2),
            Text(bio, textAlign: TextAlign.center,
                style: DbType.body.copyWith(color: c.textMuted)),
          ],
          const SizedBox(height: DbSpace.x6),
          if (_books.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: DbSpace.x3 + 2,
                crossAxisSpacing: DbSpace.x3 + 2,
                childAspectRatio: 0.62,
              ),
              itemCount: _books.length,
              itemBuilder: (_, i) => BookCard(
                book: _books[i],
                lang: lang,
                freeLabel: t.t('marketplace.free'),
                onTap: () => Navigator.pushNamed(
                  context,
                  '/marketplace/book',
                  arguments: {'bookId': _books[i]['id'].toString()},
                ),
              ),
            ),
        ],
      ),
    );
  }
}
