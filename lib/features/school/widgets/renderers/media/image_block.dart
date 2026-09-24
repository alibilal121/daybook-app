import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../theme/app_theme.dart';

class ImageBlock extends StatelessWidget {
  const ImageBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final url = (payload['url'] ?? payload['src'] ?? '').toString();
    final caption = (payload['caption'] ?? payload['title'] ?? '').toString();
    if (url.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          // Downloaded-for-offline images are rewritten to a `file://`
          // URL — load them straight off disk instead of the network.
          child: Uri.parse(url).scheme == 'file'
              ? Image.file(
                  File.fromUri(Uri.parse(url)),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    color: p.paper,
                    child: Center(child: Icon(LucideIcons.imageOff, color: p.slate)),
                  ),
                )
              : Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    color: p.paper,
                    child: Center(child: Icon(LucideIcons.imageOff, color: p.slate)),
                  ),
                ),
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(caption,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5,
                  color: p.slate,
                  fontStyle: FontStyle.italic)),
        ],
      ],
    );
  }
}
