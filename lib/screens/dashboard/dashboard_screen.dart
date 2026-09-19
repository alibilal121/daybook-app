import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../providers/app_settings_provider.dart';

import '../../widgets/notifications/notification_bell.dart';
import 'body_tab.dart';
import 'ledger_tab.dart';
import 'today_tab.dart';
import 'widgets_tab.dart';
import 'work_tab.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Nav data — mirrors React Sidebar.jsx + MobileNav.jsx 1:1
// ═══════════════════════════════════════════════════════════════════════════

class _Track {
  const _Track({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavLink {
  const _NavLink({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
}

const _tracks = <_Track>[
  _Track(
    label: 'Today',
    icon: Icons.calendar_today_outlined,
    activeIcon: Icons.calendar_month_rounded,
  ),
  _Track(
    label: 'Body',
    icon: Icons.favorite_border,
    activeIcon: Icons.favorite,
  ),
  _Track(
    label: 'Ledger',
    icon: Icons.receipt_long_outlined,
    activeIcon: Icons.receipt_long,
  ),
  _Track(
    label: 'The Work',
    icon: Icons.work_outline_rounded,
    activeIcon: Icons.work_rounded,
  ),
  _Track(
    label: 'Widgets',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
  ),
];



// ── Navigation model (mirrors React navModel.js) ──────────────────────────

class _NavGroup {
  const _NavGroup({
    required this.id,
    required this.label,
    required this.icon,
    required this.items,
  });
  final String id;
  final String label;
  final IconData icon;
  final List<_NavLink> items;
}

const _navGroups = <_NavGroup>[
  _NavGroup(
    id: 'learn', label: 'Learn', icon: Icons.book_outlined,
    items: [
      _NavLink(label: 'Overview',     icon: Icons.book_outlined,    activeIcon: Icons.book,    route: '/learn'),
      _NavLink(label: 'Vocabulary',   icon: Icons.translate,        activeIcon: Icons.translate, route: '/learn/vocabulary'),
      _NavLink(label: 'Stories',      icon: Icons.bookmark_outline, activeIcon: Icons.bookmark, route: '/learn/stories'),
      _NavLink(label: 'Achievements', icon: Icons.auto_awesome_outlined, activeIcon: Icons.auto_awesome, route: '/learn/achievements'),
    ],
  ),
  _NavGroup(
    id: 'school', label: 'School', icon: Icons.school_outlined,
    items: [
      _NavLink(label: 'Courses',      icon: Icons.school_outlined, activeIcon: Icons.school, route: '/school'),
      _NavLink(label: 'Review',       icon: Icons.repeat,          activeIcon: Icons.repeat, route: '/school/review'),
      _NavLink(label: 'Mastery',      icon: Icons.track_changes,   activeIcon: Icons.track_changes, route: '/school/mastery'),
      _NavLink(label: 'Mock exams',   icon: Icons.assignment_outlined, activeIcon: Icons.assignment, route: '/school/mock-exams'),
      _NavLink(label: 'Exam history', icon: Icons.history,         activeIcon: Icons.history, route: '/school/exam-history'),
    ],
  ),
  _NavGroup(
    id: 'practice', label: 'Practice', icon: Icons.extension_outlined,
    items: [
      _NavLink(label: 'Overview',   icon: Icons.extension_outlined, activeIcon: Icons.extension, route: '/practice'),
      _NavLink(label: 'Mistakes',   icon: Icons.error_outline,      activeIcon: Icons.error, route: '/practice/mistakes'),
      _NavLink(label: 'Match',      icon: Icons.shuffle,            activeIcon: Icons.shuffle, route: '/practice/match'),
      _NavLink(label: 'Roleplay',   icon: Icons.theater_comedy_outlined, activeIcon: Icons.theater_comedy, route: '/practice/roleplay'),
      _NavLink(label: 'Speaking',   icon: Icons.mic_none,           activeIcon: Icons.mic, route: '/practice/speaking'),
      _NavLink(label: 'Radio',      icon: Icons.radio_outlined,     activeIcon: Icons.radio, route: '/practice/radio'),
      _NavLink(label: 'Side quests',icon: Icons.flag_outlined,      activeIcon: Icons.flag, route: '/practice/quests'),
    ],
  ),
  _NavGroup(
    id: 'play', label: 'Play', icon: Icons.explore_outlined,
    items: [
      _NavLink(label: 'Adventure',   icon: Icons.explore_outlined, activeIcon: Icons.explore, route: '/adventure'),
      _NavLink(label: 'Quests',      icon: Icons.sports_martial_arts_outlined, activeIcon: Icons.sports_martial_arts, route: '/adventure/quests'),
      _NavLink(label: 'Inventory',   icon: Icons.backpack_outlined, activeIcon: Icons.backpack, route: '/adventure/inventory'),
      _NavLink(label: 'Passport',    icon: Icons.badge_outlined,    activeIcon: Icons.badge, route: '/adventure/passport'),
      _NavLink(label: 'Leaderboard', icon: Icons.emoji_events_outlined, activeIcon: Icons.emoji_events, route: '/gamification/leaderboard'),
      _NavLink(label: 'Shop',        icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag, route: '/gamification/shop'),
    ],
  ),
  _NavGroup(
    id: 'life', label: 'Life', icon: Icons.grid_view_outlined,
    items: [
      _NavLink(label: 'Body',    icon: Icons.favorite_border, activeIcon: Icons.favorite, route: '/body'),
      _NavLink(label: 'Ledger',  icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, route: '/ledger'),
      _NavLink(label: 'Work',    icon: Icons.work_outline, activeIcon: Icons.work, route: '/work'),
      _NavLink(label: 'Widgets', icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view, route: '/widgets'),
    ],
  ),
  _NavGroup(
    id: 'people', label: 'People', icon: Icons.people_outline,
    items: [
      _NavLink(label: 'Social',  icon: Icons.people_outline, activeIcon: Icons.people, route: '/social'),
      _NavLink(label: 'Friends', icon: Icons.person_add_alt_outlined, activeIcon: Icons.person_add_alt, route: '/social/friends'),
      _NavLink(label: 'Feed',    icon: Icons.rss_feed_outlined, activeIcon: Icons.rss_feed, route: '/social/feed'),
    ],
  ),
];

const _standaloneLinks = <_NavLink>[
  _NavLink(label: 'Chat',     icon: Icons.chat_bubble_outline, activeIcon: Icons.chat_bubble, route: '/chat'),
  _NavLink(label: 'Profile',  icon: Icons.person_outline,      activeIcon: Icons.person,      route: '/profile'),
  _NavLink(label: 'Settings', icon: Icons.settings_outlined,   activeIcon: Icons.settings,    route: '/settings'),
];

const _sidebarLinks = <_NavLink>[
  _NavLink(
    label: 'Learning',
    icon: Icons.school_outlined,
    activeIcon: Icons.school,
    route: '/learn',
  ),
  _NavLink(
    label: 'Practice',
    icon: Icons.fitness_center_outlined,
    activeIcon: Icons.fitness_center,
    route: '/practice',
  ),
  _NavLink(
    label: 'Roleplay',
    icon: Icons.theater_comedy_outlined,
    activeIcon: Icons.theater_comedy,
    route: '/practice/roleplay',
  ),
  _NavLink(
    label: 'Leaderboard',
    icon: Icons.emoji_events_outlined,
    activeIcon: Icons.emoji_events,
    route: '/league',
  ),
  _NavLink(
    label: 'Shop',
    icon: Icons.shopping_bag_outlined,
    activeIcon: Icons.shopping_bag,
    route: '/gem-store',
  ),
  _NavLink(
    label: 'Vocabulary',
    icon: Icons.bookmark_outline,
    activeIcon: Icons.bookmark,
    route: '/vocabulary',
  ),
  _NavLink(
    label: 'Chat',
    icon: Icons.chat_bubble_outline,
    activeIcon: Icons.chat_bubble,
    route: '/chat',
  ),
  _NavLink(
    label: 'Friends',
    icon: Icons.people_outline,
    activeIcon: Icons.people,
    route: '/social',
  ),
  _NavLink(
    label: 'Profile',
    icon: Icons.person_outline,
    activeIcon: Icons.person,
    route: '/profile',
  ),
];

const _mobileTabs = <_NavLink>[
  _NavLink(
    label: 'Home',
    icon: Icons.calendar_today_outlined,
    activeIcon: Icons.calendar_month_rounded,
    route: '/dashboard',
  ),
  _NavLink(
    label: 'Learn',
    icon: Icons.menu_book_outlined,
    activeIcon: Icons.menu_book,
    route: '/learn',
  ),
  _NavLink(
    label: 'School',
    icon: Icons.school_outlined,
    activeIcon: Icons.school,
    route: '/school',
  ),
  _NavLink(
    label: 'Chat',
    icon: Icons.chat_bubble_outline,
    activeIcon: Icons.chat_bubble,
    route: '/chat',
  ),
  _NavLink(
    label: 'You',
    icon: Icons.person_outline,
    activeIcon: Icons.person,
    route: '/profile',
  ),
];

// ═══════════════════════════════════════════════════════════════════════════
// DashboardScreen — app shell
// ═══════════════════════════════════════════════════════════════════════════

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  bool _sidebarExpanded = true;

  static const _railBreakpoint = 900.0;
  static const _expandedBreakpoint = 1180.0;

  bool get _isTouchPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  void _selectTrack(int i) {
    if (i == _selectedIndex) return;
    if (_isTouchPlatform) HapticFeedback.selectionClick();
    setState(() => _selectedIndex = i);
  }

  Widget get _tabStack => IndexedStack(
        index: _selectedIndex,
        children: const [
          TodayTab(),
          BodyTab(),
          LedgerTab(),
          WorkTab(),
          WidgetsTab(),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark
          ? SystemUiOverlayStyle.light
              .copyWith(statusBarColor: Colors.transparent)
          : SystemUiOverlayStyle.dark
              .copyWith(statusBarColor: Colors.transparent),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _railBreakpoint;
          if (wide) {
            final expanded = constraints.maxWidth >= _expandedBreakpoint;
            if (_sidebarExpanded != expanded) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _sidebarExpanded = expanded);
              });
            }
            return _desktopShell(p);
          }
          return _compactShell(p);
        },
      ),
    );
  }

  // ── Compact shell (mobile) ────────────────────────────────────────────
  Widget _compactShell(_Palette p) {
    return Scaffold(
      backgroundColor: p.paper,
      appBar: _DashAppBar(
        palette: p,
        trackIndex: _selectedIndex,
        compact: true,
        onAddEntry: _onAddEntry,
      ),
      drawer: _MobileDrawer(palette: p),
      body: _tabStack,
      bottomNavigationBar: _MobileNav(palette: p),
    );
  }

  // ── Desktop shell ─────────────────────────────────────────────────────
  Widget _desktopShell(_Palette p) {
    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Sidebar(
              palette: p,
              expanded: _sidebarExpanded,
              selectedTrack: _selectedIndex,
              onTrackTap: _selectTrack,
              onToggle: () =>
                  setState(() => _sidebarExpanded = !_sidebarExpanded),
            ),
            Container(width: 1, color: p.line),
            Expanded(
              child: Column(
                children: [
                  _DashAppBar(
                    palette: p,
                    trackIndex: _selectedIndex,
                    compact: false,
                    onAddEntry: _onAddEntry,
                  ),
                  Expanded(child: _tabStack),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onAddEntry() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add entry — coming soon')),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _DashAppBar — mirrors React AppBar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _DashAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _DashAppBar({
    required this.palette,
    required this.trackIndex,
    required this.compact,
    required this.onAddEntry,
  });

  final _Palette palette;
  final int trackIndex;
  final bool compact;
  final VoidCallback onAddEntry;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final track = _tracks[trackIndex];
    final showAddEntry = trackIndex == 0;

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.line, width: 1)),
      ),
      padding: EdgeInsets.symmetric(horizontal: compact ? 20 : 28),
      child: Row(
        children: [
          if (compact)
            Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu, color: palette.ink),
                tooltip: 'Menu',
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    track.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                      color: palette.ink,
                    ),
                  ),
                ),
                if (trackIndex == 0) ...[
                  const SizedBox(width: 12),
                  Text(
                    _shortDateLine(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: palette.slate,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showAddEntry)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _PrimaryActionButton(
                    label: 'Add entry',
                    icon: Icons.add_rounded,
                    palette: palette,
                    onPressed: onAddEntry,
                  ),
                ),
              const NotificationBell(),
              if (!compact) ...[
                const SizedBox(width: 10),
                _LiveAvatar(
                  palette: palette,
                  onTap: () => Navigator.pushNamed(context, '/profile'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.label,
    required this.icon,
    required this.palette,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final _Palette palette;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.primary,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _MobileNav — mirrors React MobileNav.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.palette});
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.line, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: _mobileTabs.map((tab) {
              final isActive = tab.route == '/dashboard';
              final color = isActive ? palette.ink : palette.slate;
              final icon = isActive ? tab.activeIcon : tab.icon;

              return Expanded(
                child: Semantics(
                  selected: isActive,
                  button: true,
                  label: tab.label,
                  child: InkWell(
                    onTap: () {
                      if (tab.route == '/dashboard') return;
                      Navigator.pushNamed(context, tab.route);
                    },
                    splashColor: palette.slate.withValues(alpha: 0.08),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 22, color: color),
                        const SizedBox(height: 3),
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 0.1,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w500,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// _Sidebar — mirrors React Sidebar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.palette,
    required this.expanded,
    required this.selectedTrack,
    required this.onTrackTap,
    required this.onToggle,
  });

  final _Palette palette;
  final bool expanded;
  final int selectedTrack;
  final ValueChanged<int> onTrackTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: expanded ? 232 : 72,
      color: palette.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.line, width: 1)),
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
                              _BrandMark(palette: palette),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Daybook',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.3,
                                    color: palette.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _IconGhostButton(
                        icon: Icons.keyboard_double_arrow_left,
                        palette: palette,
                        onTap: onToggle,
                        tooltip: 'Collapse',
                      ),
                    ],
                  )
                : Center(
                    child: _IconGhostButton(
                      icon: Icons.menu,
                      palette: palette,
                      onTap: onToggle,
                      tooltip: 'Expand',
                    ),
                  ),
          ),
          // Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              children: [
                for (var i = 0; i < _tracks.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: _tracks[i].label,
                      icon: _tracks[i].icon,
                      activeIcon: _tracks[i].activeIcon,
                      expanded: expanded,
                      isActive: i == selectedTrack,
                      palette: palette,
                      onTap: () => onTrackTap(i),
                    ),
                  ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Container(height: 1, color: palette.line),
                ),
                for (final link in _sidebarLinks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _SidebarItem(
                      label: link.label,
                      icon: link.icon,
                      activeIcon: link.activeIcon,
                      expanded: expanded,
                      isActive: false,
                      palette: palette,
                      onTap: () => Navigator.pushNamed(context, link.route),
                    ),
                  ),
              ],
            ),
          ),
          // Theme toggle
          _ThemeToggle(palette: palette, expanded: expanded),
        ],
      ),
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
    final item = Material(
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
                    Icon(
                      isActive ? activeIcon : icon,
                      size: 18,
                      color: isActive ? palette.primaryHover : palette.slate,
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
                          color: isActive ? palette.primaryInk : palette.ink,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Icon(
                    isActive ? activeIcon : icon,
                    size: 20,
                    color: isActive ? palette.primaryHover : palette.slate,
                  ),
                ),
        ),
      ),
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

  static const _items = [
    _ThemeItem(id: 0, icon: Icons.wb_sunny_outlined, label: 'Light'),
    _ThemeItem(id: 1, icon: Icons.dark_mode_outlined, label: 'Dark'),
    _ThemeItem(id: 2, icon: Icons.desktop_windows_outlined, label: 'System'),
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
                children: _items.map((it) {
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
                icon: _items[_mode].icon,
                palette: p,
                onTap: () =>
                    setState(() => _mode = (_mode + 1) % _items.length),
                tooltip: 'Theme: ${_items[_mode].label}',
              ),
            ),
    );
  }
}

class _ThemeItem {
  const _ThemeItem({
    required this.id,
    required this.icon,
    required this.label,
  });
  final int id;
  final IconData icon;
  final String label;
}

// ═══════════════════════════════════════════════════════════════════════════
// _Avatar
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
// Palette — React zinc + emerald tokens
// ═══════════════════════════════════════════════════════════════════════════

class _LiveAvatar extends StatelessWidget {
  const _LiveAvatar({
    required this.palette,
    this.onTap,
  });
  final _Palette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final name = _resolveUsername(context);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final av = Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: palette.primaryBg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: palette.primaryInk,
        ),
      ),
    );

    if (onTap == null) return av;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: av,
      ),
    );
  }

  /// Typed username from AuthProvider. Falls back to "You".
  static String _resolveUsername(BuildContext context) {
    try {
      final name = context.watch<AuthProvider>().user?.username;
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {}
    return 'You';
  }
}

class _Palette {
  const _Palette({
    required this.isDark,
    required this.paper,
    required this.surface,
    required this.ink,
    required this.slate,
    required this.line,
    required this.primary,
    required this.primaryHover,
    required this.primaryBg,
    required this.primaryInk,
  });

  final bool isDark;
  final Color paper;
  final Color surface;
  final Color ink;
  final Color slate;
  final Color line;
  final Color primary;
  final Color primaryHover;
  final Color primaryBg;
  final Color primaryInk;

  static _Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const light = _Palette(
    isDark: false,
    paper: Color(0xFFF1F4F0), // Daybook paper
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF10201C), // Daybook ink
    slate: Color(0xFF5F7069), // Daybook slate
    line: Color(0xFFDDE4DF), // Daybook line
    primary: Color(0xFF2B6E63), // Daybook pine
    primaryHover: Color(0xFF1F544B),
    primaryBg: Color(0xFFDCEBE5),
    primaryInk: Color(0xFF10201C),
  );

  static const dark = _Palette(
    isDark: true,
    paper: Color(0xFF0C1311), // Daybook dark paper
    surface: Color(0xFF141C19),
    ink: Color(0xFFE8EFEA),
    slate: Color(0xFF91A39B),
    line: Color(0xFF22302B),
    primary: Color(0xFF52C2A8), // Daybook dark pine
    primaryHover: Color(0xFF3EA88F),
    primaryBg: Color(0xFF1A302B),
    primaryInk: Color(0xFFE8EFEA),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// Helpers — kept for backward compatibility + AppBar date
// ═══════════════════════════════════════════════════════════════════════════

/// Compact date for AppBar — "Wed · 12 Sep" (matches React AppBar.jsx)
String _shortDateLine() {
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final d = DateTime.now();
  return '${days[d.weekday % 7]} · ${d.day} ${months[d.month - 1]}';
}

/// Long uppercase date — kept for any screen that imported it.
String daybookDateLine() {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final now = DateTime.now();
  return '${days[now.weekday - 1]} · ${now.day} ${months[now.month - 1]}'
      .toUpperCase();
}

// ═══════════════════════════════════════════════════════════════════════════
// _MobileDrawer — mirrors React MobileDrawer.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _MobileDrawer extends StatelessWidget {
  const _MobileDrawer({required this.palette});
  final _Palette palette;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: palette.surface,
      child: SafeArea(
        child: Column(
          children: [
            // ── Brand header ──
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.line)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: palette.primary,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.bookmark, size: 15, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Daybook',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800,
                            letterSpacing: -0.3, color: palette.ink)),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 20, color: palette.slate),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // ── Search button ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Material(
                color: palette.paper,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/search');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, size: 16, color: palette.slate),
                        const SizedBox(width: 8),
                        Text('Search',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600,
                                color: palette.slate)),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Links ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                children: [
                  // Home
                  _DrawerRow(
                    link: const _NavLink(
                      label: 'Home', icon: Icons.calendar_today_outlined,
                      activeIcon: Icons.calendar_month_rounded, route: '/dashboard',
                    ),
                    palette: palette,
                  ),

                  // Groups
                  ..._navGroups.map((g) => Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 12, bottom: 4),
                          child: Text(g.label,
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700,
                                  color: palette.slate)),
                        ),
                        ...g.items.map((item) => Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: _DrawerRow(link: item, palette: palette, nested: true),
                        )),
                      ],
                    ),
                  )),

                  // Standalone links
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _standaloneLinks
                          .map((item) => _DrawerRow(link: item, palette: palette))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),

            // ── Theme toggle ──
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: palette.line)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: const _ThemeToggleRow(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.link,
    required this.palette,
    this.nested = false,
  });
  final _NavLink link;
  final _Palette palette;
  final bool nested;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.pop(context);
          Navigator.pushNamed(context, link.route);
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: nested ? 12 : 12, vertical: 10),
          child: Row(
            children: [
              Icon(link.icon, size: 19, color: palette.slate),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  link.label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleRow extends StatefulWidget {
  const _ThemeToggleRow();
  @override
  State<_ThemeToggleRow> createState() => _ThemeToggleRowState();
}

class _ThemeToggleRowState extends State<_ThemeToggleRow> {
  @override
  Widget build(BuildContext context) {
    final palette = _Palette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final next = isDark ? ThemeMode.light : ThemeMode.dark;
          context.read<AppSettingsProvider>().setThemeMode(next);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                size: 19,
                color: palette.slate,
              ),
              const SizedBox(width: 12),
              Text(
                isDark ? 'Light mode' : 'Dark mode',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

