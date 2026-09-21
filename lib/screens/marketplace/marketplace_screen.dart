import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/widget_provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../widgets/marketplace/widget_card.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<WidgetProvider>(context, listen: false);
      provider.loadAllWidgets();
      provider.loadInstalledWidgets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final widgetProvider = Provider.of<WidgetProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marketplace'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: 'Refresh',
            onPressed: () {
              widgetProvider.loadAllWidgets();
              widgetProvider.loadInstalledWidgets();
            },
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: widgetProvider.loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6),
              )
            : widgetProvider.allWidgets.isEmpty
                ? const DbEmptyState(
                    key: ValueKey('empty'),
                    icon: LucideIcons.layoutGrid,
                    title: 'No widgets available',
                  )
                : GridView.builder(
                  key: const ValueKey('loaded'),
                  padding: const EdgeInsets.all(DbSpace.x4),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: DbSpace.x3,
                    crossAxisSpacing: DbSpace.x3,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: widgetProvider.allWidgets.length,
                  itemBuilder: (context, index) {
                    final widget = widgetProvider.allWidgets[index];
                    final isInstalled = widgetProvider.installedWidgets
                        .any((w) => w.widgetId == widget.widgetId);
                    return WidgetCard(
                      widget: widget,
                      isInstalled: isInstalled,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/widget-detail',
                          arguments: widget.widgetId,
                        );
                      },
                      onInstall: () async {
                        final success =
                            await widgetProvider.installWidget(widget.widgetId);
                        if (success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('${widget.name} installed!')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Install failed')),
                          );
                        }
                      },
                    );
                  },
                ),
      ),
    );
  }
}
