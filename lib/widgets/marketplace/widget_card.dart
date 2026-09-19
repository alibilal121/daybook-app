import 'package:flutter/material.dart';
import '../../models/widget.dart';

class WidgetCard extends StatelessWidget {
  const WidgetCard({
    super.key,
    required this.widget,
    required this.isInstalled,
    required this.onTap,
    required this.onInstall,
  });
  final WidgetModel widget;
  final bool isInstalled;
  final VoidCallback onTap;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.icon ?? '📦', style: const TextStyle(fontSize: 32)),
              const SizedBox(height: 4),
              Text(widget.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(widget.author ?? 'Unknown',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${widget.installedCount} installs',
                      style: const TextStyle(fontSize: 12)),
                  if (isInstalled)
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 16)
                  else
                    IconButton(
                      icon: const Icon(Icons.download, size: 16),
                      onPressed: onInstall,
                      color: const Color(0xFF2B6E63),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
