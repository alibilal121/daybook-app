import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/config/app_config.dart';
import '../db/db.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.name,
    this.isGroup = false,
    this.avatarUrl,
    this.size = 44,
    this.online = false,
  });

  final String name;
  final bool isGroup;
  final String? avatarUrl;
  final double size;
  final bool online;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }
    return (parts.first.characters.first + parts.elementAt(1).characters.first)
        .toUpperCase();
  }

  int get _colorIndex {
    if (name.isEmpty) return 0;
    return name.codeUnits.fold(0, (a, b) => a + b) % _palette.length;
  }

  // Distinct hues per person is a real chat-UX need — kept vivid and
  // separate from the app's own token palette on purpose, the same way
  // a calendar app gives each person their own colour independent of
  // the UI chrome around it.
  static const _palette = [
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFF7C3AED),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF0891B2),
  ];

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = _palette[_colorIndex];

    final resolvedUrl = AppConfig.resolveAssetUrl(avatarUrl);
    Widget inner;
    if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
      inner = ClipOval(
        child: Image.network(
          resolvedUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(color),
        ),
      );
    } else {
      inner = _fallback(color);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        inner,
        if (online && !isGroup)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: (size * 0.3).clamp(9, 14),
              height: (size * 0.3).clamp(9, 14),
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                // Ring in the surrounding surface colour, not a
                // hardcoded white, so the "cutout" look survives dark
                // mode instead of leaving a bright ring around it.
                border: Border.all(color: c.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fallback(Color color) {
    if (isGroup) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(LucideIcons.users, size: size * 0.52, color: color, fill: 1),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}