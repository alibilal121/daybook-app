import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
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
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(title: Text(t.t('marketplace.bundles'))),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _bundles.isEmpty
              ? Center(child: Text(t.t('marketplace.bundlesEmpty')))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _bundles.length,
                  itemBuilder: (_, i) {
                    final b = _bundles[i];
                    final name = MarketplaceApi.localized(b, 'title', lang);
                    final desc =
                        MarketplaceApi.localized(b, 'description', lang);
                    final cover = MarketplaceApi.absoluteUrl(
                        (b['cover_url'] ?? b['cover']) as String?);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/marketplace/bundle',
                          arguments: {'bundleId': b['id'].toString()},
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.line),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 70,
                                  height: 90,
                                  child: cover.isEmpty
                                      ? Container(
                                          color: p.paper,
                                          child: const Icon(Icons.collections_bookmark))
                                      : Image.network(cover, fit: BoxFit.cover),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15)),
                                    if (desc.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(desc,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 12.5, color: p.slate)),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
