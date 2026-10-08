// ═══════════════════════════════════════════════════════════════════════════
// Daybook UI kit — shared building blocks for Today, Profile and future
// screens. One place for the look (surfaces, tints, badges, motion) and
// one place for where every destination lives (DayDest).
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../db/db.dart';
import '../../core/i18n/l10n.dart';

// ── Tints ────────────────────────────────────────────────────────────────

/// iOS-style system tints used for icon tiles.
class DayTone {
  DayTone._();
  static const blue = Color(0xFF3E88F7);
  static const sky = Color(0xFF32ADE6);
  static const teal = Color(0xFF30B0C7);
  static const green = Color(0xFF34C759);
  static const amber = Color(0xFFF5A300);
  static const orange = Color(0xFFFF9500);
  static const red = Color(0xFFFF3B30);
  static const pink = Color(0xFFFF2D55);
  static const purple = Color(0xFFAF52DE);
  static const indigo = Color(0xFF5856D6);
  static const gray = Color(0xFF8E8E93);

  /// Telegram-like avatar colours, pick with [avatarFor].
  static const avatars = [
    Color(0xFFE17076),
    Color(0xFFFAA774),
    Color(0xFFA695E7),
    Color(0xFF7BC862),
    Color(0xFF6EC9CB),
    Color(0xFF65AADD),
    Color(0xFFEE7AAE),
  ];
  static Color avatarFor(String seed) =>
      avatars[seed.hashCode.abs() % avatars.length];
}

// ── Destinations ─────────────────────────────────────────────────────────
//
// Every place a shortcut can point to, defined ONCE. Each screen picks its
// own set — see `DayDest.today` and `DayDest.profile`. Rule: a destination
// appears on exactly one screen, and never duplicates a bottom-bar tab
// (/dashboard, /learn, /school, /chat, /profile).

class DayDest {
  const DayDest._(this.icon, this.tint, this.route, this._label, this._sub);
  final IconData icon;
  final Color tint;
  final String route;
  final String Function(BuildContext) _label;
  final String Function(BuildContext) _sub;

  String label(BuildContext c) => _label(c);
  String sub(BuildContext c) => _sub(c);

  // Doing things today ───────────────────────────────────────────────────
  static final practice = DayDest._(LucideIcons.target, DayTone.red,
      '/practice', (c) => c.t('today.practice'),
          (c) => c.t('auto.sharpen_your_skills'));
  static final roleplay = DayDest._(LucideIcons.messagesSquare,
      DayTone.purple, '/practice/roleplay', (c) => c.t('today.roleplay'),
          (c) => c.t('auto.practice_conversations'));
  static final quests = DayDest._(LucideIcons.zap, DayTone.orange,
      '/gamification/quests', (c) => c.t('today.quests'),
          (c) => c.t('auto.earn_bonus_xp'));
  static final vocabulary = DayDest._(LucideIcons.languages, DayTone.indigo,
      '/learn/vocabulary', (c) => c.t('dashboard.vocabulary'),
          (c) => c.t('dashboard.savedWords'));
  static final stories = DayDest._(LucideIcons.bookMarked, DayTone.sky,
      '/learn/stories', (c) => c.t('dashboard.stories'),
          (c) => c.t('dashboard.readAndListen'));
  static final leaderboard = DayDest._(LucideIcons.trophy, DayTone.amber,
      '/gamification/leaderboard', (c) => c.t('today.leaderboard'),
          (c) => c.t('auto.see_your_rank'));
  static final shop = DayDest._(LucideIcons.shoppingBag, DayTone.pink,
      '/gamification/shop', (c) => c.t('dashboard.shop'),
          (c) => c.t('dashboard.spendGems'));
  static final friends = DayDest._(LucideIcons.users, DayTone.green,
      '/social', (c) => c.t('dashboard.friends'),
          (c) => c.t('dashboard.compareProgress'));
  static final feed = DayDest._(LucideIcons.rss, DayTone.purple,
      '/social/feed', (c) => c.t('dashboard.activity'),
          (c) => c.t('dashboard.friendUpdates'));

  // About you ────────────────────────────────────────────────────────────
  static final achievements = DayDest._(LucideIcons.award, DayTone.amber,
      '/learn/achievements', (c) => c.t('profile.achievements'),
          (c) => c.t('dashboard.yourBadges'));
  static final recordings = DayDest._(LucideIcons.mic, DayTone.pink,
      '/practice/speaking', (c) => c.t('profile.myRecordings'),
          (c) => c.t('auto.speaking_practice'));
  static final settings = DayDest._(LucideIcons.settings, DayTone.gray,
      '/settings', (c) => c.t('common.settings'),
          (c) => c.t('auto.preferences'));
  static final security = DayDest._(LucideIcons.shieldCheck, DayTone.green,
      '/profile/security',
          (c) => dayTr(c, 'profile.twoFactor', 'Two-factor auth'),
          (c) => dayTr(c, 'profile.twoFactorSub', 'Extra security'));
  static final phone = DayDest._(LucideIcons.smartphone, DayTone.blue,
      '/profile/phone', (c) => c.t('profile.phoneNumber'),
          (c) => c.t('auto.verify_phone'));

  /// Shortcuts on the Today tab — things to do right now.
  static List<DayDest> get today => [
    practice,
    roleplay,
    quests,
    vocabulary,
    stories,
    leaderboard,
    shop,
    friends,
  ];

  /// Menu on the Profile tab — things about you and your account.
  static List<DayDest> get profileProgress => [achievements, recordings];
  static List<DayDest> get profileAccount => [settings];
}

// ── Surfaces & layout ────────────────────────────────────────────────────

class DaySurface extends StatelessWidget {
  const DaySurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// Section title (optional count badge + "View all" action) above a block.
class DaySection extends StatelessWidget {
  const DaySection({
    super.key,
    required this.title,
    required this.child,
    this.badge = 0,
    this.actionLabel,
    this.onAction,
    this.eyebrow,
  });
  final String title;
  final String? eyebrow;
  final Widget child;
  final int badge;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    // Title on the start side, optional action link on the end side, both on
    // one line and the same height in every section. (The old header used
    // Flexible + Spacer, which split the free space 50/50 and left the link
    // floating at a different distance from the edge in every section.)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (eyebrow != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, end: 6, bottom: 2),
            child: Text(
              eyebrow!.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DbType.label.copyWith(color: c.textMuted, fontSize: 10.5, letterSpacing: 1.1),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 6, end: 6, bottom: 6),
          child: SizedBox(
            height: 32,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.title.copyWith(
                            color: c.text,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (badge > 0) ...[
                        const SizedBox(width: 8),
                        DayCountBadge(count: badge, color: c.primary),
                      ],
                    ],
                  ),
                ),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: AlignmentDirectional.centerEnd,
                    ),
                    child: Text(
                      actionLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.body.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        height: 1.2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// ── Icons & badges ───────────────────────────────────────────────────────

/// Soft tinted square (or circle) with a coloured icon.
class DayIconTile extends StatelessWidget {
  const DayIconTile({
    super.key,
    required this.icon,
    required this.tint,
    this.size = 40,
    this.circle = false,
  });
  final IconData icon;
  final Color tint;
  final double size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.14),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.47, color: tint),
    );
  }
}

/// Solid gradient "app icon" square with white glyph (settings rows, grids).
class DayAppIcon extends StatelessWidget {
  const DayAppIcon({
    super.key,
    required this.icon,
    required this.tint,
    this.size = 52,
    this.badge = 0,
    this.shadow = true,
  });
  final IconData icon;
  final Color tint;
  final double size;
  final int badge;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.3),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(tint, Colors.white, 0.18)!, tint],
            ),
            boxShadow: shadow
                ? [
              BoxShadow(
                color: tint.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: size * 0.46, color: Colors.white),
        ),
        if (badge > 0)
          PositionedDirectional(
            top: -5,
            end: -7,
            child: DayCountBadge(count: badge, color: DayTone.red),
          ),
      ],
    );
  }
}

class DayCountBadge extends StatelessWidget {
  const DayCountBadge({super.key, required this.count, required this.color});
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class DayChip extends StatelessWidget {
  const DayChip({
    super.key,
    required this.icon,
    required this.label,
    required this.tint,
  });
  final IconData icon;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tint),
          const SizedBox(width: 6),
          Text(
            label,
            style: DbType.caption.copyWith(
              color: c.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Progress & decoration ────────────────────────────────────────────────

/// Rounded progress bar that animates in.
class DayProgressBar extends StatelessWidget {
  const DayProgressBar({
    super.key,
    required this.value,
    required this.track,
    required this.fill,
    this.height = 8,
  });
  final double value;
  final Color track;
  final Color fill;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v.clamp(0.0, 1.0),
                child: ColoredBox(color: fill),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DayBlob extends StatelessWidget {
  const DayBlob({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

/// Empty state sized for use inside a card.
class DayEmpty extends StatelessWidget {
  const DayEmpty({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      child: Column(
        children: [
          DayIconTile(icon: icon, tint: tint, size: 52),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: DbType.title.copyWith(
              color: c.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                shape: const StadiumBorder(),
                padding:
                const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Lists ────────────────────────────────────────────────────────────────

/// Settings-style row: app icon, title, subtitle, chevron.
class DayMenuRow extends StatelessWidget {
  const DayMenuRow({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.titleColor,
    this.showChevron = true,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final Color? titleColor;
  final bool showChevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              DayAppIcon(icon: icon, tint: tint, size: 34, shadow: false),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.body.copyWith(
                        color: titleColor ?? c.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                  ],
                ),
              ),
              if (showChevron)
                Icon(dayChevron(context), size: 18, color: c.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card of [DayMenuRow]s separated by inset dividers.
class DayMenuGroup extends StatelessWidget {
  const DayMenuGroup({super.key, required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.border, indent: 62),
            rows[i],
          ],
        ],
      ),
    );
  }
}

// ── Motion ───────────────────────────────────────────────────────────────

/// Shrinks slightly while pressed — physical feel for tappable cards.
class DayPressable extends StatefulWidget {
  const DayPressable({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<DayPressable> createState() => _DayPressableState();
}

class _DayPressableState extends State<DayPressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: Duration(milliseconds: _down ? 90 : 220),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Staggered fade + rise entrance.
class DayReveal extends StatelessWidget {
  const DayReveal({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;
    final delay = 55 * index;
    final total = 420 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

/// Scrollable page body: optional edge-to-edge [header] (e.g. a cover
/// photo), then [sections] with max width, gaps, staggered entrance, and
/// bottom padding that clears the floating tab bar.
class DayPage extends StatelessWidget {
  const DayPage({
    super.key,
    required this.sections,
    this.header,
    this.maxWidth = 640,
    this.gap = 20,
  });
  final List<Widget> sections;
  final Widget? header;
  final double maxWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.only(top: header == null ? 12 : 0, bottom: bottom + 40),
      children: [
        if (header != null) header!,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < sections.length; i++)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : gap),
                      child: DayReveal(index: i, child: sections[i]),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────

int dayInt(dynamic v) => v is num ? v.toInt() : 0;

/// Translation with an English fallback for keys that may not exist yet.
String dayTr(BuildContext context, String key, String fallback) {
  final v = context.t(key);
  return v == key ? fallback : v;
}

/// Like [dayTr] with an Arabic fallback, for text the server dictionary may not have yet.
String dayTrAr(BuildContext context, String key, String en, String ar) {
  final v = context.t(key);
  if (v != key) return v;
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}

IconData dayChevron(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? LucideIcons.chevronLeft
        : LucideIcons.chevronRight;

String dayThousands(int? n) {
  final v = n ?? 0;
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return v < 0 ? '-$buf' : buf.toString();
}

/// 950 → "950", 12,400 → "12.4K", 3,200,000 → "3.2M".
String dayCompact(int n) {
  if (n < 10000) return dayThousands(n);
  if (n < 1000000) {
    final k = n / 1000;
    return '${k.toStringAsFixed(k < 100 ? 1 : 0)}K';
  }
  return '${(n / 1000000).toStringAsFixed(1)}M';
}

String dayTimeAgo(BuildContext context, DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return dayTr(context, 'auto.just_now', 'now');
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inDays < 1) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w';
  return '${(diff.inDays / 30).floor()}mo';
}

Color? dayParseHex(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? null : Color(n);
}
