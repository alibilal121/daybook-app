import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../models/widget.dart';
import '../../providers/widget_provider.dart';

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
    _widget = provider.allWidgets.firstWhere(
      (w) => w.widgetId == widget.widgetId,
      orElse: () => throw Exception('Widget not found'),
    );
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final widget = _widget!;
    final provider = Provider.of<WidgetProvider>(context);
    final isInstalled =
        provider.installedWidgets.any((w) => w.widgetId == widget.widgetId);

    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(widget.icon ?? '📦', style: const TextStyle(fontSize: 48)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.name,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('By ${widget.author ?? 'Unknown'}',
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Text(widget.description ?? 'No description available'),
            const SizedBox(height: 16),
            Row(
              children: [
                Chip(label: Text(widget.category ?? 'General')),
                const SizedBox(width: 8),
                Chip(label: Text('Version ${widget.version ?? '1.0.0'}')),
                const SizedBox(width: 8),
                Chip(label: Text('${widget.installedCount} installs')),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (isInstalled) {
                    await provider.uninstallWidget(widget.widgetId);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${widget.name} uninstalled')),
                      );
                    }
                  } else {
                    final success =
                        await provider.installWidget(widget.widgetId);
                    if (mounted) {
                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${widget.name} installed!')),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Install failed')),
                        );
                      }
                    }
                  }
                  setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isInstalled ? Colors.red : const Color(0xFF2B6E63),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(isInstalled ? 'Uninstall' : 'Install Widget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
