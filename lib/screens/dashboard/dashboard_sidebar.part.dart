part of 'dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
// _Sidebar — mirrors React Sidebar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _Sidebar extends StatefulWidget {
  const _Sidebar({
    required this.palette,
    required this.expanded,
    required this.currentRoute,
    required this.onNavigate,
    required this.onToggle,
  });

  final _Palette palette;
  final bool expanded;
  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback onToggle;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  static const _prefsKey = 'daybook:nav-groups';
  Set<String> _open = {'languages', 'school'};

  @override
  void initState() {
    super.initState();
    _loadOpen();
  }

  Future<void> _loadOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && mounted) {
        final list = (jsonDecode(raw) as List).cast<String>();
        setState(() => _open = list.toSet());
      }
    } catch (_) {}
  }

  Future<void> _saveOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_open.toList()));
    } catch (_) {}
  }

  void _toggle(String id) {
    setState(() {
      if (_open.contains(id)) {
        _open.remove(id);
      } else {
        _open.add(id);
      }
    });
    _saveOpen();
  }

  bool _isActive(String route) =>
      _activeMenuRoute(context, widget.currentRoute) == route;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final expanded = widget.expanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: expanded ? 232 : 72,
      color: p.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ──
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line, width: 1)),
            ),
            child: expanded
                ? Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              _BrandMark(palette: p),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Erydu',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.3,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _IconGhostButton(
                        icon: LucideIcons.chevronsLeft,
                        palette: p,
                        onTap: widget.onToggle,
                        tooltip: context.t('auto.collapse'),
                      ),
                    ],
                  )
                : Center(
                    child: _IconGhostButton(
                      icon: LucideIcons.menu,
                      palette: p,
                      onTap: widget.onToggle,
                      tooltip: context.t('auto.expand'),
                    ),
                  ),
          ),

          // ── Body ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              children: [
                // Top — Home
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: _SidebarItem(
                    label: _tr(context, 'nav.coherent.home', 'Home'),
                    icon: LucideIcons.calendar,
                    activeIcon: LucideIcons.calendarCheck,
                    expanded: expanded,
                    isActive: _isActive('/dashboard'),
                    palette: p,
                    onTap: () => widget.onNavigate('/dashboard'),
                  ),
                ),

                // Search button (expanded only)
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                    child: Material(
                      color: p.paper,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => Navigator.pushNamed(context, '/search'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: p.line),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(LucideIcons.search,
                                  size: 15, color: p.slate),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.t('nav.search'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.slate,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: p.line),
                                ),
                                child: Text(
                                  '⌘K',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.slate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Divider
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Container(height: 1, color: p.line),
                ),

                // ── 6 collapsible groups ──
                for (final g in _navGroups(context)) ...[
                  _SidebarGroupHeader(
                    group: g,
                    expanded: expanded,
                    open: _open.contains(g.id),
                    palette: p,
                    onToggle: () => _toggle(g.id),
                  ),
                  if (_open.contains(g.id) && expanded)
                    ...g.items.map((item) {
                      final swapInShell = _shellSections.contains(item.route);
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(start: 14),
                        child: _SidebarItem(
                          label: item.label,
                          icon: item.icon,
                          activeIcon: item.activeIcon,
                          expanded: expanded,
                          isActive: _isActive(item.route),
                          palette: p,
                          onTap: () {
                            if (swapInShell) {
                              widget.onNavigate(item.route);
                            } else {
                              Navigator.pushNamed(context, item.route);
                            }
                          },
                        ),
                      );
                    }),
                ],

                // ── Standalone links ──
                for (final link in _standaloneLinks(context))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: link.label,
                      icon: link.icon,
                      activeIcon: link.activeIcon,
                      expanded: expanded,
                      isActive: _isActive(link.route),
                      palette: p,
                      onTap: () {
                        if (link.route == '/support') {
                          showSupportSheet(context);
                        } else if (_shellSections.contains(link.route)) {
                          widget.onNavigate(link.route);
                        } else {
                          Navigator.pushNamed(context, link.route);
                        }
                      },
                    ),
                  ),

                const SizedBox(height: 10),
                _SidebarItem(
                  label: Localizations.localeOf(context).languageCode == 'ar'
                      ? 'تسجيل الخروج'
                      : context.t('nav.logout'),
                  icon: LucideIcons.logOut,
                  activeIcon: LucideIcons.logOut,
                  expanded: expanded,
                  isActive: false,
                  palette: p,
                  onTap: () => _confirmSidebarLogout(context),
                ),
                const SizedBox(height: 12),

                // ── Legal ──
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: Text(
                    context.t('nav.legal'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: p.slate,
                    ),
                  ),
                ),
                for (final link in _legalLinks(context))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: link.label,
                      icon: link.icon,
                      activeIcon: link.activeIcon,
                      expanded: expanded,
                      isActive: false,
                      palette: p,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LegalScreen(
                            slug: link.route.replaceFirst('/legal/', ''),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          _ThemeToggle(palette: p, expanded: expanded),
        ],
      ),
    );
  }
}

// ── Sidebar group header (collapsible) ─────────────────────────────
class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader({
    required this.group,
    required this.expanded,
    required this.open,
    required this.palette,
    required this.onToggle,
  });
  final _NavGroup group;
  final bool expanded;
  final bool open;
  final _Palette palette;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tile = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onToggle,
        child: Container(
          height: 38,
          padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
          child: expanded
              ? Row(
                  children: [
                    group.id == 'library'
                        ? _MenuGlyph(
                            kind: 'library',
                            fallback: group.icon,
                            t: 1,
                            fill: open ? 1 : 0,
                            color: p.slate,
                            cutout: p.surface,
                          )
                        : Icon(group.icon, size: 17, color: p.slate),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: p.slate,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(LucideIcons.chevronDown,
                          size: 16, color: p.slate),
                    ),
                  ],
                )
              : Center(
                  child: group.id == 'library'
                      ? _MenuGlyph(
                          kind: 'library',
                          fallback: group.icon,
                          t: 1,
                          fill: open ? 1 : 0,
                          color: p.slate,
                          cutout: p.surface,
                        )
                      : Icon(group.icon, size: 20, color: p.slate),
                ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: group.label,
      child: expanded ? tile : Tooltip(message: group.label, child: tile),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.palette});
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: palette.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: const Text(
        'D',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _IconGhostButton extends StatelessWidget {
  const _IconGhostButton({
    required this.icon,
    required this.palette,
    required this.onTap,
    this.tooltip,
  });
  final IconData icon;
  final _Palette palette;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 17, color: palette.slate),
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _SidebarItem
// ═══════════════════════════════════════════════════════════════════════════

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.expanded,
    required this.isActive,
    required this.palette,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool expanded;
  final bool isActive;
  final _Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = Stack(
      children: [
        Material(
          color: isActive ? palette.primaryBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            hoverColor: palette.slate.withValues(alpha: 0.06),
            splashColor: palette.primary.withValues(alpha: 0.08),
            child: Container(
              height: 38,
              padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
              child: expanded
                  ? Row(
                      children: [
                        icon == LucideIcons.library
                            ? _MenuGlyph(
                                kind: 'library',
                                fallback: icon,
                                t: 1,
                                fill: isActive ? 1 : 0,
                                color: isActive
                                    ? palette.primaryHover
                                    : palette.slate,
                                cutout: palette.surface,
                              )
                            : Icon(
                                isActive ? activeIcon : icon,
                                size: 18,
                                color: isActive
                                    ? palette.primaryHover
                                    : palette.slate,
                              ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  isActive ? FontWeight.w600 : FontWeight.w500,
                              color:
                                  isActive ? palette.primaryInk : palette.ink,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: icon == LucideIcons.library
                          ? _MenuGlyph(
                              kind: 'library',
                              fallback: icon,
                              t: 1,
                              fill: isActive ? 1 : 0,
                              color: isActive
                                  ? palette.primaryHover
                                  : palette.slate,
                              cutout: palette.surface,
                            )
                          : Icon(
                              isActive ? activeIcon : icon,
                              size: 20,
                              color: isActive
                                  ? palette.primaryHover
                                  : palette.slate,
                            ),
                    ),
            ),
          ),
        ),
        // Ribbon on the leading edge — the sidebar's version of "you are here"
        if (isActive)
          const PositionedDirectional(
            start: -6,
            top: 9,
            child: DbRibbon.vertical(),
          ),
      ],
    );

    return Semantics(
      selected: isActive,
      button: true,
      label: label,
      child: expanded ? item : Tooltip(message: label, child: item),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _ThemeToggle — Light / Dark / System (React ThemeToggle.jsx)
// ═══════════════════════════════════════════════════════════════════════════

class _ThemeToggle extends StatefulWidget {
  const _ThemeToggle({required this.palette, required this.expanded});
  final _Palette palette;
  final bool expanded;

  @override
  State<_ThemeToggle> createState() => _ThemeToggleState();
}

class _ThemeToggleState extends State<_ThemeToggle> {
  int _mode = 2; // 0=light, 1=dark, 2=system

  List<_ThemeItem> _items(BuildContext context) => [
        _ThemeItem(
            id: 0,
            icon: LucideIcons.sun,
            label: context.t('settings.themeLight')),
        _ThemeItem(
            id: 1,
            icon: LucideIcons.moon,
            label: context.t('settings.themeDark')),
        _ThemeItem(
            id: 2,
            icon: LucideIcons.monitor,
            label: context.t('settings.themeSystem')),
      ];

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.line, width: 1)),
      ),
      child: widget.expanded
          ? Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: p.paper,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: _items(context).map((it) {
                  final active = it.id == _mode;
                  return Expanded(
                    child: Tooltip(
                      message: it.label,
                      child: Material(
                        color: active ? p.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => setState(() => _mode = it.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Icon(
                              it.icon,
                              size: 15,
                              color: active ? p.ink : p.slate,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            )
          : Center(
              child: _IconGhostButton(
                icon: _items(context)[_mode].icon,
                palette: p,
                onTap: () => setState(
                    () => _mode = (_mode + 1) % _items(context).length),
                tooltip: context.t('ui.theme', {'v0': (_items(context)[_mode].label).toString()}),
              ),
            ),
    );
  }
}
