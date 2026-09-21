import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});
  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  late final MarketplaceApi _api;
  List<Map<String, dynamic>> _teachers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    final list = await _api.teachers();
    if (!mounted) return;
    setState(() { _teachers = list; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(t.t('marketplace.teachers'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6))
            : _teachers.isEmpty
                ? DbEmptyState(
                    key: const ValueKey('empty'),
                    icon: LucideIcons.userCircle,
                    title: t.t('marketplace.teachersEmpty'),
                  )
                : ListView.builder(
                    key: const ValueKey('loaded'),
                    padding: const EdgeInsets.all(DbSpace.x4),
                    itemCount: _teachers.length,
                    itemBuilder: (_, i) {
                      final teacher = _teachers[i];
                      final name =
                          (teacher['name'] ?? teacher['username'] ?? '').toString();
                      final bio = (teacher['bio'] ?? '').toString();
                      final avatar = MarketplaceApi.absoluteUrl(
                          (teacher['avatar_url'] ?? teacher['avatar']) as String?);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: DbSpace.x3),
                        child: DbCard(
                          padding: EdgeInsets.zero,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/marketplace/teacher',
                            arguments: {'teacherId': teacher['id'].toString()},
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: DbSpace.x4, vertical: DbSpace.x3),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: c.primarySubtle,
                                  backgroundImage:
                                      avatar.isEmpty ? null : NetworkImage(avatar),
                                  child: avatar.isEmpty
                                      ? Text(name.isNotEmpty ? name[0] : '?',
                                          style: DbType.title.copyWith(color: c.primary))
                                      : null,
                                ),
                                const SizedBox(width: DbSpace.x3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(name, style: DbType.title.copyWith(color: c.text)),
                                      if (bio.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(bio,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: DbType.caption.copyWith(color: c.textMuted)),
                                      ],
                                    ],
                                  ),
                                ),
                                Icon(LucideIcons.chevronRight, color: c.textFaint),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
