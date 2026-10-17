import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Shared, flat Erydu iconography. All application symbols use Lucide.
///
/// The old artwork API is retained for callers while the image dependency
/// is removed. App bars, sidebars and bottom navigation are not modified.
class EryduArt extends StatelessWidget {
  const EryduArt(
    this.name, {
    super.key,
    this.size = 24,
    this.fallback = '✨',
    this.semanticLabel,
    this.color,
  });

  final String name;
  final double size;

  /// Kept for compatibility with existing named parameters, not rendered.
  final String fallback;
  final String? semanticLabel;
  final Color? color;

  static const Map<String, IconData> _icons = {
    'heart': LucideIcons.heart,
    'heart_shiny': LucideIcons.heartPulse,
    'heart_empty': LucideIcons.heart,
    'heart_broken': LucideIcons.heartCrack,
    'gem': LucideIcons.gem,
    'flame': LucideIcons.flame,
    'wind': LucideIcons.wind,
    'freeze': LucideIcons.snowflake,
    'star': LucideIcons.star,
    'star_struck': LucideIcons.star,
    'trophy': LucideIcons.trophy,
    'medal': LucideIcons.medal,
    'medal_gold': LucideIcons.medal,
    'crown': LucideIcons.crown,
    'award': LucideIcons.award,
    'target': LucideIcons.target,
    'lightning': LucideIcons.zap,
    'sparkle': LucideIcons.sparkles,
    'party': LucideIcons.partyPopper,
    'book': LucideIcons.bookOpen,
    'book_open': LucideIcons.bookOpen,
    'book_blue': LucideIcons.bookMarked,
    'school': LucideIcons.graduationCap,
    'microphone': LucideIcons.mic,
    'headphone': LucideIcons.headphones,
    'speaker': LucideIcons.volume2,
    'radio': LucideIcons.radio,
    'earth': LucideIcons.globe,
    'bulb': LucideIcons.lightbulb,
    'chat': LucideIcons.messageCircle,
    'backpack': LucideIcons.backpack,
    'compass': LucideIcons.compass,
    'world_map': LucideIcons.map,
    'joystick': LucideIcons.gamepad2,
    'gift': LucideIcons.gift,
    'lock': LucideIcons.lock,
    'unlock': LucideIcons.lockOpen,
    'check': LucideIcons.check,
    'shield': LucideIcons.shieldCheck,
    'offline': LucideIcons.wifiOff,
    'download': LucideIcons.download,
    'calendar': LucideIcons.calendarCheck,
    'people': LucideIcons.users,
    'flag': LucideIcons.flag,
    'clapper': LucideIcons.clapperboard,
    'music': LucideIcons.music,
    'scroll': LucideIcons.scrollText,
    'rocket': LucideIcons.rocket,
    'calculator': LucideIcons.calculator,
    'dna': LucideIcons.dna,
    'microscope': LucideIcons.microscope,
    'flask': LucideIcons.flaskConical,
    'brain': LucideIcons.brain,
    'ruler': LucideIcons.ruler,
    'palette': LucideIcons.palette,
    'drama': LucideIcons.drama,
    'sports': LucideIcons.dumbbell,
    'notes': LucideIcons.fileText,
    'bell': LucideIcons.bell,
    'monitor': LucideIcons.monitor,
    'languages': LucideIcons.languages,
    'sun': LucideIcons.sun,
    'sprout': LucideIcons.sprout,
  };

  static const Map<String, Color> _accents = {
    'heart': Color(0xFFE05269),
    'heart_shiny': Color(0xFFE05269),
    'heart_broken': Color(0xFFE05269),
    'gem': Color(0xFF168DC8),
    'flame': Color(0xFFE88A28),
    'freeze': Color(0xFF4295D1),
    'star': Color(0xFFE4A42A),
    'trophy': Color(0xFFD8A126),
    'medal_gold': Color(0xFFD8A126),
    'crown': Color(0xFFD8A126),
    'lightning': Color(0xFFE4A42A),
  };

  @override
  Widget build(BuildContext context) {
    return Icon(
      _icons[name] ?? LucideIcons.sparkles,
      size: size,
      color: color ?? _accents[name],
      semanticLabel: semanticLabel,
    );
  }
}

/// Unicode is intentionally preserved for chat messages and reactions.
/// These are emoji characters, not application UI icons.
class EryduEmoji extends StatelessWidget {
  const EryduEmoji(this.emoji, {super.key, this.size = 24});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
        emoji,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: size * .83, height: 1.15),
      );
}

/// Server-defined emoji labels used as *UI icons* are shown as matching
/// Lucide vectors. Do not use this for actual chat emoji or language flags.
class EryduBadgeIcon extends StatelessWidget {
  const EryduBadgeIcon(this.emoji, {super.key, this.size = 24, this.color});

  final String emoji;
  final double size;
  final Color? color;

  static const Map<String, String> _emojiNames = {
    '❤️': 'heart',
    '♥️': 'heart',
    '💔': 'heart_broken',
    '🔥': 'flame',
    '💨': 'wind',
    '💎': 'gem',
    '⭐': 'star',
    '🌟': 'star',
    '🏆': 'trophy',
    '🥇': 'medal_gold',
    '🥈': 'medal',
    '🥉': 'medal',
    '🎖️': 'medal',
    '👑': 'crown',
    '🎁': 'gift',
    '🎯': 'target',
    '⚡': 'lightning',
    '✨': 'sparkle',
    '🎉': 'party',
    '🚀': 'rocket',
    '📚': 'book_open',
    '📖': 'book_open',
    '📘': 'book_blue',
    '📕': 'book',
    '🎓': 'school',
    '🏫': 'school',
    '🧭': 'compass',
    '🗺️': 'world_map',
    '🌍': 'earth',
    '🌎': 'earth',
    '🌏': 'earth',
    '🌐': 'earth',
    '💡': 'bulb',
    '🔒': 'lock',
    '🔓': 'unlock',
    '✅': 'check',
    '✔️': 'check',
    '❄️': 'freeze',
    '🎮': 'joystick',
    '🎒': 'backpack',
    '🎤': 'microphone',
    '🎧': 'headphone',
    '💬': 'chat',
    '🎬': 'clapper',
    '🎵': 'music',
    '📜': 'scroll',
    '🏁': 'flag',
    '🚩': 'flag',
    '👥': 'people',
    '🤝': 'people',
    '🛡️': 'shield',
    '🧮': 'calculator',
    '🔢': 'calculator',
    '📐': 'ruler',
    '🧬': 'dna',
    '🔬': 'microscope',
    '🧪': 'flask',
    '⚗️': 'flask',
    '🧠': 'brain',
    '🎨': 'palette',
    '🎭': 'drama',
    '⚽': 'sports',
    '🏀': 'sports',
    '📝': 'notes',
    '✍️': 'notes',
    '📊': 'notes',
    '🔔': 'bell',
    '💻': 'monitor',
    '🗣️': 'languages',
    '☀️': 'sun',
    '🌱': 'sprout',
  };

  @override
  Widget build(BuildContext context) {
    // Country flags communicate the actual course language; keep them Unicode.
    if (emoji.runes.length == 2 &&
        emoji.runes.every((r) => r >= 0x1F1E6 && r <= 0x1F1FF)) {
      return EryduEmoji(emoji, size: size);
    }
    final name = _emojiNames[emoji] ?? 'sparkle';
    return EryduArt(name, size: size, color: color, semanticLabel: emoji);
  }
}

/// Preserve existing layout/semantics for semantic Lucide symbols while
/// removing the previous 3D image substitution.
class EryduSymbol extends StatelessWidget {
  const EryduSymbol({
    super.key,
    required this.icon,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
}
