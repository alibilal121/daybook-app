import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/widget_provider.dart';
import '../../core/i18n/l10n.dart';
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
        title: Text(context.t('nav.marketplace')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw),
            tooltip: context.t('auto.refresh'),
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
                ? DbEmptyState(
                    key: const ValueKey('empty'),
                    icon: widgetProvider.loadFailed
                        ? LucideIcons.wifiOff
                        : LucideIcons.layoutGrid,
                    title: widgetProvider.loadFailed
                        ? context.t('auto.couldnt_load_widgets')
                        : context.t('auto.no_widgets_available'),
                    body: widgetProvider.loadFailed
                        ? context.t('auto.check_your_connection_and_try_again')
                        : null,
                    actionLabel: widgetProvider.loadFailed ? context.t('common.retry') : null,
                    onAction: widgetProvider.loadFailed
                        ? () {
                            widgetProvider.loadAllWidgets();
                            widgetProvider.loadInstalledWidgets();
                          }
                        : null,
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
                        if (!context.mounted) return;
                        if (success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('${widget.name} installed!')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.t('auto.install_failed'))),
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
