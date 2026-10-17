import '../brand/erydu_icons.dart';
// ═══════════════════════════════════════════════════════════════════════════
// Profile parts — shared visual pieces for "my profile" (ProfileScreen) and
// "someone else's profile" (UserProfileScreen), so both read as one family.
//
//   PfCover       edge-to-edge cover: photo, or a notebook-grid backdrop that
//                 echoes the Daybook logo and fades into the page
//   PfAvatarRing  brand-gradient ring around an avatar
//   PfSummary     one card, several stat cells split by hairlines (+ footer)
//   PfStatGrid    icon · number · label tiles in an even grid
//   PfMiniStat    compact icon + value + label row
//   PfHeatmap     activity squares with a Less → More legend
// ═══════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

import '../db/db.dart';
import 'daybook_ui.dart';

// ── Cover ────────────────────────────────────────────────────────────────

class PfCover extends StatelessWidget {
  const PfCover({super.key, required this.height, this.url});
  final double height;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = url != null && url!.isNotEmpty;
    const backdrop = _NotebookBackdrop();

    return SizedBox(
      height: height,
      width: double.infinity,
      child: hasPhoto
          ? Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => backdrop,
                ),
                // Keeps overlaid buttons legible on bright photos.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x33000000), Color(0x00000000)],
                      stops: [0, 0.55],
                    ),
                  ),
                ),
              ],
            )
          : backdrop,
    );
  }
}

/// Soft brand tint + notebook grid (the logo's page), fading into the page
/// background at the bottom. Light on purpose: AppBar icons float over it.
class _NotebookBackdrop extends StatelessWidget {
  const _NotebookBackdrop();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.primary.withValues(alpha: 0.14),
                c.accent.withValues(alpha: 0.10),
              ],
            ),
          ),
        ),
        CustomPaint(
          painter: _GridPainter(color: c.primary.withValues(alpha: 0.08)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [bg.withValues(alpha: 0), bg],
              stops: const [0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.color});
  final Color color;
  static const double _step = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = _step; x < size.width; x += _step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = _step; y < size.height; y += _step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => old.color != color;
}

// ── Avatar ring ──────────────────────────────────────────────────────────

/// Adds 12 px to the avatar's diameter (3 px gradient + 3 px gap, ×2).
class PfAvatarRing extends StatelessWidget {
  const PfAvatarRing({super.key, required this.child});
  final Widget child;
  static const double extra = 12;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.primary, c.accent],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
        child: child,
      ),
    );
  }
}

// ── Summary card ─────────────────────────────────────────────────────────

class PfSummaryCell {
  const PfSummaryCell({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color tint;
  final String value;
  final String label;
}

class PfSummary extends StatelessWidget {
  const PfSummary({super.key, required this.cells, this.footer});
  final List<PfSummaryCell> cells;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                for (var i = 0; i < cells.length; i++) ...[
                  if (i > 0)
                    VerticalDivider(
                      width: 1,
                      indent: 4,
                      endIndent: 4,
                      color: c.border,
                    ),
                  Expanded(child: _cell(c, cells[i])),
                ],
              ],
            ),
          ),
          if (footer != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: c.border),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: footer!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(DbColors c, PfSummaryCell d) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EryduSymbol(icon: d.icon, size: 26, color: d.tint),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              d.value,
              maxLines: 1,
              style: DbType.titleLg.copyWith(
                color: c.text,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            d.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

// ── Stat grid ────────────────────────────────────────────────────────────

class PfStat {
  const PfStat(this.icon, this.tint, this.value, this.label);
  final IconData icon;
  final Color tint;
  final String value;
  final String label;
}

class PfStatGrid extends StatelessWidget {
  const PfStatGrid({super.key, required this.items, this.columns = 3});
  final List<PfStat> items;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DaySurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth < 300 ? 2 : columns;
          final rows = (items.length / cols).ceil();
          return Column(
            children: [
              for (var r = 0; r < rows; r++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var col = 0; col < cols; col++)
                        Expanded(
                          child: r * cols + col < items.length
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 16),
                                  decoration: BoxDecoration(
                                    border: BorderDirectional(
                                      end: col < cols - 1
                                          ? BorderSide(color: c.border)
                                          : BorderSide.none,
                                      bottom: r < rows - 1
                                          ? BorderSide(color: c.border)
                                          : BorderSide.none,
                                    ),
                                  ),
                                  child: _tile(c, items[r * cols + col]),
                                )
                              : const SizedBox(),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(DbColors c, PfStat d) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        EryduSymbol(icon: d.icon, color: d.tint, size: 45),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            d.value,
            maxLines: 1,
            style: DbType.titleLg.copyWith(
              color: c.text,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          d.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: DbType.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}

// ── Mini stat ────────────────────────────────────────────────────────────

class PfMiniStat extends StatelessWidget {
  const PfMiniStat({
    super.key,
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Row(
      children: [
        EryduSymbol(icon: icon, color: tint, size: 43),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(
                  color: c.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Heatmap ──────────────────────────────────────────────────────────────

/// [levels]: one value per day — 0 = no activity, 0..1 = intensity.
class PfHeatmap extends StatelessWidget {
  const PfHeatmap({
    super.key,
    required this.levels,
    required this.lessLabel,
    required this.moreLabel,
    this.columns = 15,
  });
  final List<double> levels;
  final String lessLabel;
  final String moreLabel;
  final int columns;

  static Color shade(Color base, double level) => level <= 0
      ? base.withValues(alpha: 0.09)
      : base.withValues(alpha: 0.30 + 0.70 * level.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 5.0;
            final cell = (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final l in levels)
                  Container(
                    width: cell,
                    height: cell,
                    decoration: BoxDecoration(
                      color: shade(c.primary, l),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(lessLabel, style: DbType.caption.copyWith(color: c.textFaint)),
            const SizedBox(width: 6),
            for (final l in const [0.0, 0.35, 0.7, 1.0]) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: shade(c.primary, l),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 3),
            ],
            const SizedBox(width: 3),
            Text(moreLabel, style: DbType.caption.copyWith(color: c.textFaint)),
          ],
        ),
      ],
    );
  }
}
