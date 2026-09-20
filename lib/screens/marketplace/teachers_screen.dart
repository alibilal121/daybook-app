import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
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
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(t.t('marketplace.teachers'))),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _teachers.isEmpty
              ? Center(child: Text(t.t('marketplace.teachersEmpty')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _teachers.length,
                  itemBuilder: (_, i) {
                    final teacher = _teachers[i];
                    final name =
                        (teacher['name'] ?? teacher['username'] ?? '').toString();
                    final bio = (teacher['bio'] ?? '').toString();
                    final avatar = MarketplaceApi.absoluteUrl(
                        (teacher['avatar_url'] ?? teacher['avatar']) as String?);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        tileColor: p.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: p.line),
                        ),
                        leading: CircleAvatar(
                          backgroundImage:
                              avatar.isEmpty ? null : NetworkImage(avatar),
                          child: avatar.isEmpty
                              ? Text(name.isNotEmpty ? name[0] : '?')
                              : null,
                        ),
                        title: Text(name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: bio.isEmpty
                            ? null
                            : Text(bio,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/marketplace/teacher',
                          arguments: {'teacherId': teacher['id'].toString()},
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
