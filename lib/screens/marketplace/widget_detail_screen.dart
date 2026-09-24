import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../models/widget.dart';
import '../../providers/widget_provider.dart';
import '../../core/i18n/l10n.dart';

class WidgetDetailScreen extends StatefulWidget {
  const WidgetDetailScreen({super.key, required this.widgetId});
  final String widgetId;

  @override
  State<WidgetDetailScreen> createState() => _WidgetDetailScreenState();
}

class _WidgetDetailScreenState extends State<WidgetDetailScreen> {
  WidgetModel? _widget;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWidget();
  }

  void _loadWidget() {
    final provider = Provider.of<WidgetProvider>(context, listen: false);
    WidgetModel? found;
    for (final w in provider.allWidgets) {
      if (w.widgetId == widget.widgetId) {
        found = w;
        break;
      }
    }
    setState(() {
      _widget = found;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (_loading) {
      return Scaffold(
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbCourseCardSkeleton(),
        ),
      );
    }
    if (_widget == null) {
      return Scaffold(
        body: DbEmptyState(
          icon: LucideIcons.alertCircle,
          title: context.t('auto.widget_not_found'),
          actionLabel: context.t('common.retry'),
          onAction: () {
            setState(() => _loading = true);
            _loadWidget();
          },
        ),
      );
    }
    final widget = _widget!;
    final provider = Provider.of<WidgetProvider>(context);
    final isInstalled =
        provider.installedWidgets.any((w) => w.widgetId == widget.widgetId);

    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: Padding(
        padding: const EdgeInsets.all(DbSpace.x6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(widget.icon ?? '📦', style: const TextStyle(fontSize: 48)),
                const SizedBox(width: DbSpace.x4),
                Expanded(
                  child: Text(widget.name, style: DbType.heading.copyWith(color: c.text)),
                ),
              ],
            ),
            const SizedBox(height: DbSpace.x4),
            Text('By ${widget.author ?? 'Unknown'}',
                style: DbType.caption.copyWith(color: c.textMuted)),
            const SizedBox(height: DbSpace.x2),
            Text(widget.description ?? context.t('auto.no_description_available'),
                style: DbType.body.copyWith(color: c.text)),
            const SizedBox(height: DbSpace.x4),
            Wrap(
              spacing: DbSpace.x2,
              runSpacing: DbSpace.x2,
              children: [
                DbPill(label: widget.category ?? 'General', color: c.textMuted),
                DbPill(label: 'Version ${widget.version ?? '1.0.0'}', color: c.textMuted),
                DbPill(label: '${widget.installedCount} installs', color: c.textMuted),
              ],
            ),
            const Spacer(),
            DbButton(
              label: isInstalled ? 'Uninstall' : 'Install Widget',
              expand: true,
              size: DbButtonSize.lg,
              variant: isInstalled ? DbButtonVariant.danger : DbButtonVariant.primary,
              onPressed: () async {
                if (isInstalled) {
                  await provider.uninstallWidget(widget.widgetId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${widget.name} uninstalled')),
                    );
                  }
                } else {
                  final success =
                      await provider.installWidget(widget.widgetId);
                  if (context.mounted) {
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${widget.name} installed!')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(context.t('auto.install_failed'))),
                      );
                    }
                  }
                }
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }
}
