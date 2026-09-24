import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late final MarketplaceApi _api;
  List<Map<String, dynamic>> _cats = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    final c = await _api.categories();
    if (!mounted) return;
    setState(() { _cats = c; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(t.t('marketplace.categories'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6))
            : ListView.separated(
                key: const ValueKey('loaded'),
                padding: const EdgeInsets.all(DbSpace.x4),
                itemCount: _cats.length,
                separatorBuilder: (_, __) => const SizedBox(height: DbSpace.x2),
                itemBuilder: (_, i) {
                  final cat = _cats[i];
                  final name = MarketplaceApi.localized(cat, 'name', lang);
                  return DbCard(
                    padding: EdgeInsets.zero,
                    // NOTE: '/marketplace/books' (MarketplaceHomeScreen) is the
                    // book catalog; it does not yet read a category/grade filter
                    // from route arguments (app.dart builds it with no args), so
                    // tapping a category opens the full catalog rather than a
                    // filtered one. Wiring the filter through requires a route
                    // table change, which is out of scope here.
                    onTap: () =>
                        Navigator.pushNamed(context, '/marketplace/books'),
                    child: DbListRow(
                      title: name,
                      trailing: Icon(LucideIcons.chevronRight, color: DbColors.of(context).textFaint),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
