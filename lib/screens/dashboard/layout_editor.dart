import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/widget.dart';
import '../../models/widget_layout.dart';
import '../../providers/layout_provider.dart';
import '../../providers/widget_provider.dart';

/// Full-screen editor: shows every installed widget, and lets the user drag
/// each one into a zone (Home / Sidebar / Bottom / Hidden).
class LayoutEditorScreen extends StatelessWidget {
  const LayoutEditorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final layout = context.watch<LayoutProvider>();
    final widgetProvider = context.watch<WidgetProvider>();
    final installed = widgetProvider.installedWidgets;

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        backgroundColor: p.paper,
        elevation: 0,
        foregroundColor: p.ink,
        title: Text(
          context.t('auto.customize_dashboard'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: p.accent),
            child: Text(
              context.t('common.done'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: installed.isEmpty
          ? _empty(context, p)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _hint(context, p),
                const SizedBox(height: 20),
                _zoneSection(
                  context,
                  p,
                  layout,
                  installed,
                  WidgetZone.homeGrid,
                  context.t('auto.home_grid'),
                  context.t('auto.widgets_that_appear_on_your_home_screen'),
                ),
                const SizedBox(height: 16),
                _zoneSection(
                  context,
                  p,
                  layout,
                  installed,
                  WidgetZone.sidebar,
                  context.t('auto.sidebar'),
                  context.t('auto.widgets_pinned_to_the_sidebar_desktop_only'),
                ),
                const SizedBox(height: 16),
                _zoneSection(
                  context,
                  p,
                  layout,
                  installed,
                  WidgetZone.bottomBar,
                  context.t('auto.bottom_bar'),
                  context.t('auto.quick_access_widgets_mobile_only'),
                ),
                const SizedBox(height: 16),
                _zoneSection(
                  context,
                  p,
                  layout,
                  installed,
                  WidgetZone.hidden,
                  context.t('auto.hidden'),
                  context.t('auto.installed_but_not_shown_on_the_dashboard'),
                ),
              ],
            ),
    );
  }

  Widget _empty(BuildContext context, _Palette p) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.layoutGrid, size: 56, color: p.slate),
              const SizedBox(height: 16),
              Text(
                context.t('auto.no_widgets_installed'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.t('auto.install_widgets_from_the_marketplace_to_customize_your_dashb'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.slate),
              ),
            ],
          ),
        ),
      );

  Widget _hint(BuildContext context, _Palette p) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.accent.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.pointer, color: p.accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.t('auto.long_press_any_widget_and_drag_it_to_the_zone_where_you_want'),
                style: TextStyle(fontSize: 13.5, color: p.ink),
              ),
            ),
          ],
        ),
      );

  Widget _zoneSection(
    BuildContext context,
    _Palette p,
    LayoutProvider layout,
    List<WidgetModel> installed,
    WidgetZone zone,
    String title,
    String subtitle,
  ) {
    final zoneIds = layout.layout.inZone(zone).map((p) => p.widgetId).toSet();
    final zoneWidgets =
        installed.where((w) => zoneIds.contains(w.widgetId)).toList();

    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) {
        final id = details.data;
        if (id.isEmpty) return;
        context.read<LayoutProvider>().moveWidget(id, zone, 0);
      },
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hovering ? p.accent : p.line,
              width: hovering ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 12, color: p.slate),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${zoneWidgets.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (zoneWidgets.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    context.t('auto.drop_widgets_here'),
                    style: TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: p.slate,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: zoneWidgets
                      .map((w) => _DraggableChip(
                            widget: w,
                            palette: p,
                            currentZone: zone,
                          ))
                      .toList(),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Draggable chip ─────────────────────────────────────────────────────────

class _DraggableChip extends StatelessWidget {
  const _DraggableChip({
    required this.widget,
    required this.palette,
    required this.currentZone,
  });

  final WidgetModel widget;
  final _Palette palette;
  final WidgetZone currentZone;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.icon ?? '📦', style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(
            widget.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );

    // Long-press to drag
    return LongPressDraggable<String>(
      data: widget.widgetId,
      feedback: Material(
        color: Colors.transparent,
        child: Opacity(
          opacity: 0.85,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.icon ?? '📦', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  widget.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: chip),
      child: chip,
    );
  }
}

// ─── Palette ────────────────────────────────────────────────────────────────

class _Palette {
  const _Palette({
    required this.isDark,
    required this.paper,
    required this.surface,
    required this.ink,
    required this.slate,
    required this.line,
    required this.accent,
  });

  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color accent;

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = _Palette(
    isDark: false,
    paper: Color(0xFFF2F5F1),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10201C),
    slate: Color(0xFF6B7C76),
    line: Color(0xFFDCE4DE),
    accent: Color(0xFF6C5CE7),
  );

  static const dark = _Palette(
    isDark: true,
    paper: Color(0xFF0D1614),
    surface: Color(0xFF14211E),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF8FA39C),
    line: Color(0xFF27352F),
    accent: Color(0xFF8B7CF0),
  );
}
