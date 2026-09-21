import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import 'marketplace_api.dart';

class BundlesScreen extends StatefulWidget {
  const BundlesScreen({super.key});
  @override
  State<BundlesScreen> createState() => _BundlesScreenState();
}

class _BundlesScreenState extends State<BundlesScreen> {
  late final MarketplaceApi _api;
  List<Map<String, dynamic>> _bundles = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _api = MarketplaceApi(context.read<ApiClient>());
    _load();
  }

  Future<void> _load() async {
    final list = await _api.bundles();
    if (!mounted) return;
    setState(() { _bundles = list; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().strings;
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(t.t('marketplace.bundles'))),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6))
            : _bundles.isEmpty
                ? DbEmptyState(
                    key: const ValueKey('empty'),
                    icon: LucideIcons.bookMarked,
                    title: t.t('marketplace.bundlesEmpty'),
                  )
                : ListView.builder(
                    key: const ValueKey('loaded'),
                    padding: const EdgeInsets.all(DbSpace.x4),
                    itemCount: _bundles.length,
                    itemBuilder: (_, i) {
                      final b = _bundles[i];
                      final name = MarketplaceApi.localized(b, 'title', lang);
                      final desc =
                          MarketplaceApi.localized(b, 'description', lang);
                      final cover = MarketplaceApi.absoluteUrl(
                          (b['cover_url'] ?? b['cover']) as String?);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: DbSpace.x3),
                        child: DbCard(
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/marketplace/bundle',
                            arguments: {'bundleId': b['id'].toString()},
                          ),
                          padding: const EdgeInsets.all(DbSpace.x3),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: DbRadius.rMd,
                                child: SizedBox(
                                  width: 70,
                                  height: 90,
                                  child: cover.isEmpty
                                      ? Container(
                                          color: c.surfaceAlt,
                                          child: Icon(LucideIcons.bookMarked,
                                              color: c.textFaint))
                                      : Image.network(cover, fit: BoxFit.cover),
                                ),
                              ),
                              const SizedBox(width: DbSpace.x3),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: DbType.title.copyWith(
                                            color: c.text, fontSize: 15)),
                                    if (desc.isNotEmpty) ...[
                                      const SizedBox(height: DbSpace.x1),
                                      Text(desc,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: DbType.caption.copyWith(
                                              color: c.textMuted, fontSize: 12.5)),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(LucideIcons.chevronRight, color: c.textFaint),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
