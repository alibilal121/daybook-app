import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/i18n/l10n.dart';
import '../../../../theme/app_theme.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Result + answer contract (matches existing Flutter AnswerCallback)
// ═══════════════════════════════════════════════════════════════════════════

class GameResult {
  final double score;
  final double max;
  final String? note;
  GameResult({required this.score, required this.max, this.note});
  double get ratio => max > 0 ? (score / max).clamp(0.0, 1.0) : 1.0;
  int get stars => ratio >= 0.9 ? 3 : ratio >= 0.6 ? 2 : ratio > 0 ? 1 : 0;
}

typedef GameAnswerCallback = void Function({
  required bool isCorrect,
  required double score,
  required Map<String, dynamic> answerJson,
});

// ═══════════════════════════════════════════════════════════════════════════
// Category themes (ports THEMES from gameKit.jsx)
// ═══════════════════════════════════════════════════════════════════════════

class GameTheme {
  final Color band;
  final Color soft;
  final Color accent;
  final Color dark;
  const GameTheme({
    required this.band,
    required this.soft,
    required this.accent,
    required this.dark,
  });
}

GameTheme themeForCategory(String? category) {
  switch (category) {
    case 'check':
      return const GameTheme(
        band: Color(0xFF0284C7), soft: Color(0xFFE0F2FE),
        accent: Color(0xFF0284C7), dark: Color(0xFF075985),
      );
    case 'words':
      return const GameTheme(
        band: Color(0xFF4F46E5), soft: Color(0xFFE0E7FF),
        accent: Color(0xFF4F46E5), dark: Color(0xFF3730A3),
      );
    case 'logic':
      return const GameTheme(
        band: Color(0xFF059669), soft: Color(0xFFD1FAE5),
        accent: Color(0xFF059669), dark: Color(0xFF065F46),
      );
    case 'visual':
      return const GameTheme(
        band: Color(0xFFEA580C), soft: Color(0xFFFFEDD5),
        accent: Color(0xFFEA580C), dark: Color(0xFF9A3412),
      );
    case 'arcade':
      return const GameTheme(
        band: Color(0xFFE11D48), soft: Color(0xFFFFE4E6),
        accent: Color(0xFFE11D48), dark: Color(0xFF9F1239),
      );
    case 'class':
      return const GameTheme(
        band: Color(0xFF7C3AED), soft: Color(0xFFEDE9FE),
        accent: Color(0xFF7C3AED), dark: Color(0xFF5B21B6),
      );
    default:
      return const GameTheme(
        band: Color(0xFF4F46E5), soft: Color(0xFFE0E7FF),
        accent: Color(0xFF4F46E5), dark: Color(0xFF3730A3),
      );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Arabic-aware text normalization (critical port of norm() from gameKit.jsx)
// ═══════════════════════════════════════════════════════════════════════════

const Map<String, String> _arabicDigits = {
  '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
  '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
  '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4',
  '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9',
};

final _diacritics = RegExp(
  r'[\u0300-\u036f\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640]',
);

String _foldDigits(String s) =>
    s.replaceAllMapped(RegExp(r'[٠-٩۰-۹]'), (m) => _arabicDigits[m[0]] ?? m[0]!);

String norm(String? input, {bool strict = false}) {
  var t = _foldDigits(input ?? '');
  if (strict) return t.trim().replaceAll(RegExp(r'\s+'), ' ');
  t = t.replaceAll(_diacritics, '')
      .replaceAll('ى', 'ي').replaceAll('ی', 'ي')
      .replaceAll('ک', 'ك').replaceAll('ٱ', 'ا')
      .replaceAll(RegExp(r'["“”«»]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'[.!?؟،,;:]+$'), '');
  return t.toLowerCase();
}

bool isLetter(String c) => RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(c);

// ═══════════════════════════════════════════════════════════════════════════
// parseBlanks — shared by fillBlanks, dragWords, markWords
// Input: "The Sun is a *star*.\nThe planet is *Mercury*."
// Output: [text, blank(answers), text, blank, text...]
// ═══════════════════════════════════════════════════════════════════════════

class BlankPart {
  final String? text;
  final int? blankIndex;
  final List<String> answers;
  final int width;
  const BlankPart.text(this.text)
      : blankIndex = null, answers = const [], width = 0;
  const BlankPart.blank(this.blankIndex, this.answers, this.width) : text = null;
  bool get isBlank => blankIndex != null;
}

List<BlankPart> parseBlanks(String? text) {
  final out = <BlankPart>[];
  final s = text ?? '';
  final re = RegExp(r'\*([^*\n]+)\*');
  var last = 0;
  var i = 0;
  for (final m in re.allMatches(s)) {
    if (m.start > last) out.add(BlankPart.text(s.substring(last, m.start)));
    final answers = m[1]!.split('/').map((a) => a.trim()).where((a) => a.isNotEmpty).toList();
    if (answers.isNotEmpty) {
      final w = answers.map((a) => a.runes.length).reduce(max);
      out.add(BlankPart.blank(i++, answers, w));
    }
    last = m.end;
  }
  if (last < s.length) out.add(BlankPart.text(s.substring(last)));
  return out;
}

// ═══════════════════════════════════════════════════════════════════════════
// tokenizeMarks — splits text into target/punct/space tokens
// Used by custom.markWords
// ═══════════════════════════════════════════════════════════════════════════

class MarkToken {
  final String word;
  final bool isTarget;
  final bool isPunct;
  final bool isSpace;
  const MarkToken(this.word, {this.isTarget = false, this.isPunct = false, this.isSpace = false});
}

List<MarkToken> tokenizeMarks(String? text) {
  final out = <MarkToken>[];
  final s = text ?? '';
  final re = RegExp(r'\*([^*\n]+)\*|(\s+)|([^\s*]+)');
  for (final m in re.allMatches(s)) {
    if (m[1] != null) {
      out.add(MarkToken(m[1]!, isTarget: true));
    } else if (m[2] != null) {
      out.add(MarkToken(m[2]!, isSpace: true));
    } else if (m[3] != null) {
      final w = m[3]!;
      if (RegExp(r'^[\p{P}\p{S}]+$', unicode: true).hasMatch(w)) {
        out.add(MarkToken(w, isPunct: true));
      } else {
        out.add(MarkToken(w));
      }
    }
  }
  return out;
}

// ═══════════════════════════════════════════════════════════════════════════
// Deterministic shuffle (seed-based, for stable re-renders)
// ═══════════════════════════════════════════════════════════════════════════

int hashStr(String s) {
  var h = 2166136261;
  for (var i = 0; i < s.length; i++) {
    h ^= s.codeUnitAt(i);
    h = (h * 16777619) & 0xFFFFFFFF;
  }
  return h;
}

List<T> shuffleWithSeed<T>(List<T> list, int seed) {
  final r = Random(seed);
  final a = List<T>.from(list);
  for (var i = a.length - 1; i > 0; i--) {
    final j = r.nextInt(i + 1);
    final tmp = a[i];
    a[i] = a[j];
    a[j] = tmp;
  }
  return a;
}

// ═══════════════════════════════════════════════════════════════════════════
// UI primitives — Tile, GameShell, Stat, Hint, Heart
// ═══════════════════════════════════════════════════════════════════════════

enum TileState { idle, sel, ok, bad, miss, used, solid, soft }

class GameTile extends StatelessWidget {
  const GameTile({
    super.key,
    required this.child,
    this.state = TileState.idle,
    this.theme,
    this.onTap,
    this.disabled = false,
    this.padding,
    this.minWidth,
    this.minHeight,
  });
  final Widget child;
  final TileState state;
  final GameTheme? theme;
  final VoidCallback? onTap;
  final bool disabled;
  final EdgeInsets? padding;
  final double? minWidth;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final t = theme ?? themeForCategory('words');
    late Color bg, border, fg;
    switch (state) {
      case TileState.idle:
        bg = Colors.white; border = const Color(0xFFE4E4E7); fg = const Color(0xFF27272A); break;
      case TileState.sel:
        bg = t.soft; border = t.accent; fg = t.dark; break;
      case TileState.ok:
        bg = const Color(0xFFECFDF5); border = const Color(0xFF10B981); fg = const Color(0xFF065F46); break;
      case TileState.bad:
        bg = const Color(0xFFFFE4E6); border = const Color(0xFFE11D48); fg = const Color(0xFF881337); break;
      case TileState.miss:
        bg = const Color(0xFFFFFBEB); border = const Color(0xFFF59E0B); fg = const Color(0xFF78350F); break;
      case TileState.used:
        bg = const Color(0xFFF4F4F5); border = const Color(0xFFE4E4E7); fg = const Color(0xFFA1A1AA); break;
      case TileState.solid:
        bg = t.band; border = Colors.transparent; fg = Colors.white; break;
      case TileState.soft:
        bg = const Color(0xFFFAFAFA); border = const Color(0xFFE4E4E7); fg = const Color(0xFF3F3F46); break;
    }
    return Opacity(
      opacity: disabled && state != TileState.used ? 0.55 : 1,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: BoxConstraints(
              minWidth: minWidth ?? 0,
              minHeight: minHeight ?? 0,
            ),
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: border, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: DefaultTextStyle(
              style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 15),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class GameShell extends StatelessWidget {
  const GameShell({
    super.key,
    required this.icon,
    required this.label,
    required this.title,
    required this.theme,
    required this.child,
    this.stats,
    this.footer,
    this.result,
    this.onRetry,
    this.onReveal,
  });

  final String icon;
  final String label;
  final String title;
  final GameTheme theme;
  final Widget child;
  final List<Widget>? stats;
  final Widget? footer;
  final GameResult? result;
  final VoidCallback? onRetry;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: theme.band,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(icon, style: const TextStyle(fontSize: 20)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w500)),
                        Text(title.isEmpty ? label : title,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17, color: Colors.white, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  if (stats != null) ...stats!,
                ],
              ),
            ),
            // Body
            Padding(padding: const EdgeInsets.all(14), child: child),
            // Result bar
            if (result != null) _ResultBar(result: result!, theme: theme, onRetry: onRetry, onReveal: onReveal),
            // Footer
            if (result == null && footer != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.paper,
                  border: Border(top: BorderSide(color: p.line)),
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.result, required this.theme, this.onRetry, this.onReveal});
  final GameResult result;
  final GameTheme theme;
  final VoidCallback? onRetry;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final msg = [context.t('auto.keep_practising'), context.t('auto.good_try'), context.t('auto.great_work'), 'Perfect!'][result.stars];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.paper,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Row(
            children: List.generate(3, (i) => Icon(
              i < result.stars ? LucideIcons.star : LucideIcons.star,
              color: i < result.stars ? const Color(0xFFF59E0B) : p.line,
              size: 26,
            )),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msg, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text(
                  '${result.score.toStringAsFixed(1)} / ${result.max.toStringAsFixed(0)}',
                  style: TextStyle(fontSize: 12, color: p.slate),
                ),
              ],
            ),
          ),
          if (onReveal != null && result.ratio < 1)
            TextButton(onPressed: onReveal, child: Text(context.t('auto.answers'))),
          if (onRetry != null)
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(backgroundColor: theme.band),
              child: Text(context.t('game.playAgain')),
            ),
        ],
      ),
    );
  }
}

class GameStat extends StatelessWidget {
  const GameStat({super.key, required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        value,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
      ),
    );
  }
}

class GameHint extends StatelessWidget {
  const GameHint({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: TextStyle(fontSize: 13, color: AppPalette.of(context).slate)),
    );
  }
}
