part of 'dashboard_screen.dart';

class _MobileDrawer extends StatefulWidget {
  const _MobileDrawer({
    required this.palette,
    required this.onNavigate,
    required this.currentRoute,
  });
  final _Palette palette;
  final ValueChanged<String> onNavigate;
  final String currentRoute;

  @override
  State<_MobileDrawer> createState() => _MobileDrawerState();
}

class _MobileDrawerState extends State<_MobileDrawer> {
  static const _prefsKey = 'daybook:nav-groups';
  Set<String> _open = {
    ...(_drawerOpenCache ?? const {'languages', 'school'})
  };
  bool _instant = false;

  @override
  void initState() {
    super.initState();
    if (_drawerOpenCache == null) _hydrate();
  }

  Future<void> _hydrate() async {
    await _preloadDrawerOpenGroups();
    final saved = _drawerOpenCache;
    if (!mounted || saved == null || setEquals(saved, _open)) return;
    setState(() {
      _open = {...saved};
      _instant = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _instant = false);
  }

  Future<void> _saveOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_open.toList()));
    } catch (_) {}
  }

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_open.contains(id)) {
        _open.remove(id);
      } else {
        _open.add(id);
      }
      _drawerOpenCache = {..._open};
    });
    _saveOpen();
  }

  _Palette get p => widget.palette;

  bool _isActive(String route) =>
      _activeMenuRoute(context, widget.currentRoute) == route;

  void _go(String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    if (_shellSections.contains(route)) {
      widget.onNavigate(route);
    } else {
      navigator.pushNamed(route);
    }
  }

  void _goUtility(String route) {
    if (route == '/support') {
      final navigator = Navigator.of(context);
      final parentContext = navigator.context;
      navigator.pop();
      showSupportSheet(parentContext);
      return;
    }
    _go(route);
  }

  void _openLegal(String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => LegalScreen(slug: route.replaceFirst('/legal/', '')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final width = math.min(mq.size.width * 0.86, 340.0);

    // Tabs and profile avatar already expose these routes on mobile.
    const bottomTabRoutes = {
      '/dashboard',
      '/learn',
      '/school',
      '/chat',
      '/profile'
    };
    const avatarHeaderRoutes = {'/settings'};
    final groups = [
      for (final group in _navGroups(context))
        _NavGroup(
          id: group.id,
          label: group.label,
          icon: group.icon,
          items: [
            for (final item in group.items)
              if (!bottomTabRoutes.contains(item.route)) item,
          ],
        ),
    ].where((group) => group.items.isNotEmpty).toList();
    final utilityLinks = [
      for (final link in _standaloneLinks(context))
        if (!bottomTabRoutes.contains(link.route) &&
            !avatarHeaderRoutes.contains(link.route))
          link,
    ];

    return Drawer(
      width: width,
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadiusDirectional.horizontal(end: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DrawerProfileHeader(
              palette: p,
              onOpenProfile: () => _go('/profile'),
              onOpenSettings: () => _go('/settings'),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 20),
                children: [
                  _DrawerLabel(palette: p, text: context.t('nav.explore')),
                  for (final g in groups) ...[
                    if (g.items.length == 1)
                      _DrawerCard(
                        palette: p,
                        children: [
                          _DrawerItem(
                            palette: p,
                            icon: g.items.first.icon,
                            label: g.items.first.label,
                            tile: true,
                            active: _isActive(g.items.first.route),
                            onTap: () => _go(g.items.first.route),
                          ),
                        ],
                      )
                    else
                      _DrawerGroup(
                        palette: p,
                        group: g,
                        open: _open.contains(g.id),
                        animate: !_instant,
                        isActive: _isActive,
                        onToggle: () => _toggle(g.id),
                        onTapItem: _go,
                      ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  for (final link in utilityLinks) ...[
                    _DrawerCard(
                      palette: p,
                      children: [
                        _DrawerItem(
                          palette: p,
                          icon: link.icon,
                          activeIcon: link.activeIcon,
                          label: link.label,
                          tile: true,
                          active: _isActive(link.route),
                          onTap: () => _goUtility(link.route),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  _DrawerCard(
                    palette: p,
                    children: [
                      _DrawerItem(
                        palette: p,
                        icon: LucideIcons.logOut,
                        label:
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? 'تسجيل الخروج'
                                : context.t('nav.logout'),
                        active: false,
                        tile: true,
                        onTap: () =>
                            _confirmSidebarLogout(context, drawer: true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            Divider(height: 1, color: p.line),
            Padding(
              padding: EdgeInsets.fromLTRB(12, 4, 12, mq.padding.bottom + 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (i, link) in _legalLinks(context).indexed) ...[
                        if (i > 0) Text('·', style: TextStyle(color: p.slate)),
                        TextButton(
                          onPressed: () => _openLegal(link.route),
                          style: TextButton.styleFrom(
                            foregroundColor: p.slate,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            link.label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Opacity(
                      opacity: 0.7,
                      child: const EryduDrawerLogo(compact: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerProfileHeader extends StatelessWidget {
  const _DrawerProfileHeader({
    required this.palette,
    required this.onOpenProfile,
    required this.onOpenSettings,
  });
  final _Palette palette;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final user = context.watch<AuthProvider>().user;
    final name = user?.username ?? '';
    final email = user?.email ?? '';
    final avatarUrl = AppConfig.resolveAssetUrl(user?.avatar);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onOpenProfile,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      _DrawerAvatar(palette: p, name: name, url: avatarUrl),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? context.t('nav.profile') : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    email.isNotEmpty
                                        ? email
                                        : dayTr(context, 'drawer.viewProfile',
                                            'View profile'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: p.slate,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Directionality.of(context) ==
                                          TextDirection.rtl
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 14,
                                  color: p.slate,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('nav.settings'),
            onPressed: onOpenSettings,
            icon: Icon(LucideIcons.settings, size: 20, color: p.slate),
          ),
          PopupMenuButton<ThemeMode>(
            tooltip: Localizations.localeOf(context).languageCode == 'ar'
                ? 'المظهر'
                : context.t('settings.appearance'),
            initialValue: context.watch<AppSettingsProvider>().themeMode,
            onSelected: (mode) {
              HapticFeedback.selectionClick();
              context.read<AppSettingsProvider>().setThemeMode(mode);
            },
            icon: Icon(
              switch (context.watch<AppSettingsProvider>().themeMode) {
                ThemeMode.dark => LucideIcons.moon,
                ThemeMode.light => LucideIcons.sun,
                ThemeMode.system => LucideIcons.monitor,
              },
              size: 20,
              color: p.slate,
            ),
            itemBuilder: (context) {
              final ar = Localizations.localeOf(context).languageCode == 'ar';
              final selected = context.read<AppSettingsProvider>().themeMode;
              return [
                for (final option in [
                  (mode: ThemeMode.dark, label: ar ? 'داكن' : 'Dark'),
                  (mode: ThemeMode.light, label: ar ? 'فاتح' : 'Light'),
                  (mode: ThemeMode.system, label: ar ? 'النظام' : 'System'),
                ])
                  CheckedPopupMenuItem<ThemeMode>(
                      value: option.mode,
                      checked: selected == option.mode,
                      child: Text(option.label)),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _DrawerAvatar extends StatelessWidget {
  const _DrawerAvatar({
    required this.palette,
    required this.name,
    required this.url,
  });
  final _Palette palette;
  final String name;
  final String? url;

  static const double _size = 50;

  @override
  Widget build(BuildContext context) {
    final tone = DayTone.avatarFor(name);
    final initial = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(tone, Colors.white, 0.22)!, tone],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.primary, DayTone.teal],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, color: palette.paper),
        child: ClipOval(
          child: SizedBox(
            width: _size,
            height: _size,
            child: (url != null && url!.isNotEmpty)
                ? Image.network(
                    url!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => initial,
                  )
                : initial,
          ),
        ),
      ),
    );
  }
}

class _DrawerLabel extends StatelessWidget {
  const _DrawerLabel({required this.palette, required this.text});
  final _Palette palette;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 18, 8, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: palette.slate,
        ),
      ),
    );
  }
}

class _DrawerCard extends StatelessWidget {
  const _DrawerCard({required this.palette, required this.children});
  final _Palette palette;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: palette.line, indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}
