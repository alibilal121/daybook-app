import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../../providers/social_provider.dart';
import '../../models/chat.dart';
import '../../models/social.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';
import '../../widgets/daybook_ui/daybook_ui.dart';
import 'search_index.dart';
import '../../core/auth/auth_provider.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Global search — restyled.
//
// Opening it (empty query) shows, in priority order:
//   1. Recent people (Telegram-style avatar row)
//   2. "What you can search" — People · Pages & features · Messages,
//      tap one to narrow the search to it
//   3. Quick links to the most used pages
//
// Typing shows results in the same priority: People → Pages → Messages,
// each in its own card, matched text highlighted, "See all" to narrow.
// Scope chips (All · People · Pages · Messages) under the search field.
//
// Search calls, debounce, recents storage and navigation are unchanged.
// ═══════════════════════════════════════════════════════════════════════════

enum _Scope { all, people, pages, messages }

class SearchPaletteScreen extends StatefulWidget {
  const SearchPaletteScreen({super.key});
  @override
  State<SearchPaletteScreen> createState() => _SearchPaletteScreenState();
}

class _SearchPaletteScreenState extends State<SearchPaletteScreen> {
  final _ctl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  int _seq = 0;

  List<SearchResult> _people = [];
  List<Map<String, dynamic>> _recent = [];
  List<MessageSearchHit> _messages = [];
  bool _loading = false;
  _Scope _scope = _Scope.all;

  /// How many rows each section shows in "All" before "See all".
  static const _preview = 4;

  /// Most-used destinations, shown as quick links when the query is empty.
  static const _quickRoutes = [
    '/learn',
    '/school',
    '/review',
    '/social/friends',
    '/settings',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    _loadRecent();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    final trimmed = q.trim();
    if (trimmed.length < 2) {
      _seq++;
      setState(() {
        _people = [];
        _messages = [];
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(trimmed));
  }

  Future<void> _run(String q) async {
    final seq = ++_seq;
    setState(() => _loading = true);
    final chat = context.read<ChatProvider>();
    final social = context.read<SocialProvider>();
    try {
      final results = await Future.wait([
        chat.searchMessages(q),
        social.searchUsers(q),
      ]);
      if (!mounted || seq != _seq) return;
      setState(() {
        _messages = results[0] as List<MessageSearchHit>;
        _people = results[1] as List<SearchResult>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _messages = [];
        _people = [];
        _loading = false;
      });
    }
  }

  void _clearQuery() {
    _debounce?.cancel();
    _seq++;
    setState(() {
      _ctl.clear();
      _people = [];
      _messages = [];
      _loading = false;
    });
    _focus.requestFocus();
  }

  void _setScope(_Scope s) {
    setState(() => _scope = s);
    _focus.requestFocus();
  }

  void _goNav(SearchEntry e) {
    Navigator.pop(context);
    Navigator.pushNamed(context, e.route);
  }

  static const _recentKeyBase = 'search_recent_users_v1';

  /// Per-user storage key so recents don't leak between accounts.
  String _recentKey(BuildContext ctx) {
    final uid = ctx.read<AuthProvider>().user?.id;
    return '${_recentKeyBase}_${uid ?? 'anon'}';
  }

  Future<void> _loadRecent() async {
    final key = _recentKey(context);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) setState(() => _recent = list);
    } catch (_) {}
  }

  Future<void> _persistRecent() async {
    final key = _recentKey(context);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(_recent));
    } catch (_) {}
  }

  void _pushRecent(SearchResult person) {
    final entry = {'id': person.id, 'username': person.username};
    setState(() {
      _recent.removeWhere((e) => e['id'] == person.id);
      _recent.insert(0, entry);
      if (_recent.length > 10) _recent = _recent.sublist(0, 10);
    });
    _persistRecent();
  }

  Future<void> _clearRecent() async {
    final key = _recentKey(context);
    setState(() => _recent = []);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }

  void _removeRecent(int userId) {
    setState(() {
      _recent.removeWhere((e) => e['id'] == userId);
    });
    _persistRecent();
  }

  SearchResult _recentToSearchResult(Map<String, dynamic> m) => SearchResult(
        id: (m['id'] as num?)?.toInt() ?? 0,
        username: m['username']?.toString() ?? '',
        totalXp: 0,
        streak: 0,
        isFriend: false,
        alreadyRequested: false,
      );

  void _goPerson(SearchResult person) {
    _pushRecent(person);
    Navigator.pop(context);
    Navigator.pushNamed(context, '/profile/view',
        arguments: {'userId': person.id});
  }

  void _goMessage(MessageSearchHit hit) {
    Navigator.pop(context);
    Navigator.pushNamed(context, '/chat/thread', arguments: {
      'chatId': hit.conversationId,
      'messageId': hit.id,
    });
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final allNav = kSearchIndex(context);
    final query = _ctl.text.trim();

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        toolbarHeight: 60,
        title: _SearchField(
          controller: _ctl,
          focusNode: _focus,
          hint: _hintFor(context),
          onChanged: (q) {
            _onChanged(q);
            setState(() {}); // refresh page results + clear button
          },
          onClear: _clearQuery,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                context.t('common.close'),
                style: DbType.body.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Column(
            children: [
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  children: [
                    for (final s in _Scope.values)
                      _ScopeChip(
                        label: _scopeLabel(context, s),
                        icon: _scopeIcon(s),
                        selected: _scope == s,
                        onTap: () => _setScope(s),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 2,
                child: null, // loading now shows skeleton sections
              ),
            ],
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: query.isEmpty
            ? _idle(context, allNav)
            : _results(context, allNav, query),
      ),
    );
  }

  String _hintFor(BuildContext context) {
    switch (_scope) {
      case _Scope.people:
        return dayTr(context, 'search.hintPeople', 'Search people by username');
      case _Scope.pages:
        return dayTr(context, 'search.hintPages', 'Search pages and features');
      case _Scope.messages:
        return dayTr(context, 'search.hintMessages', 'Search your messages');
      case _Scope.all:
        return dayTr(
            context, 'search.hintAll', 'Search people, pages or messages');
    }
  }

  String _scopeLabel(BuildContext context, _Scope s) {
    switch (s) {
      case _Scope.all:
        return dayTr(context, 'notif.all', 'All');
      case _Scope.people:
        return context.t('search.people');
      case _Scope.pages:
        return dayTr(context, 'search.pages', 'Pages');
      case _Scope.messages:
        return context.t('search.messages');
    }
  }

  IconData _scopeIcon(_Scope s) {
    switch (s) {
      case _Scope.all:
        return LucideIcons.search;
      case _Scope.people:
        return LucideIcons.users;
      case _Scope.pages:
        return LucideIcons.layoutGrid;
      case _Scope.messages:
        return LucideIcons.messageCircle;
    }
  }

  ListView _list(Key key, List<Widget> children) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListView(
      key: key,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottom + 32),
      children: children,
    );
  }

  // ── Idle: what the user sees when the search opens ───────────────────

  Widget _idle(BuildContext context, List<SearchEntry> allNav) {
    final c = DbColors.of(context);
    final showRecent =
        _recent.isNotEmpty && (_scope == _Scope.all || _scope == _Scope.people);

    final guide = <(_Scope, IconData, Color, String, String)>[
      (
        _Scope.people,
        LucideIcons.users,
        DayTone.green,
        context.t('search.people'),
        dayTr(context, 'search.guidePeople', 'Find friends by their username'),
      ),
      (
        _Scope.pages,
        LucideIcons.layoutGrid,
        DayTone.purple,
        dayTr(context, 'search.pagesFeatures', 'Pages & features'),
        dayTr(context, 'search.guidePages',
            'Lessons, practice, school, settings…'),
      ),
      (
        _Scope.messages,
        LucideIcons.messageCircle,
        DayTone.blue,
        context.t('search.messages'),
        dayTr(context, 'search.guideMessages', 'Words from any of your chats'),
      ),
    ];

    final quick = [
      for (final r in _quickRoutes)
        ...allNav.where((e) => e.route == r).take(1),
    ];
    final quickLinks = quick.isNotEmpty ? quick : allNav.take(6).toList();

    return _list(ValueKey('idle-$_scope'), [
      if (showRecent) ...[
        _Header(
          title: context.t('search.recent'),
          action: dayTr(context, 'search.clear', 'Clear'),
          onAction: _clearRecent,
        ),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final r in _recent)
                _RecentPerson(
                  username: r['username']?.toString() ?? '',
                  onTap: () => _goPerson(_recentToSearchResult(r)),
                  onRemove: () => _removeRecent(_recentToSearchResult(r).id),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],

      // Everything except "Pages" gets the guide; "Pages" browses them all.
      if (_scope != _Scope.pages) ...[
        _Header(
          title: _scope == _Scope.all
              ? dayTr(context, 'search.whatYouCanSearch', 'What you can search')
              : dayTr(context, 'search.tip', 'Tip'),
        ),
        DayMenuGroup(rows: [
          for (final g in guide)
            if (_scope == _Scope.all || _scope == g.$1)
              DayMenuRow(
                icon: g.$2,
                tint: g.$3,
                title: g.$4,
                subtitle: g.$5,
                showChevron: _scope == _Scope.all,
                onTap: () => _setScope(g.$1),
              ),
        ]),
        if (_scope != _Scope.all)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
            child: Text(
              dayTr(context, 'search.minChars',
                  'Type at least 2 letters to start searching.'),
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ),
      ],

      if (_scope == _Scope.all && quickLinks.isNotEmpty) ...[
        const SizedBox(height: 8),
        _Header(title: dayTr(context, 'search.quickLinks', 'Quick links')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in quickLinks)
              _QuickLink(
                label: e.label,
                icon: _iconFor(e.route),
                onTap: () => _goNav(e),
              ),
          ],
        ),
      ],

      if (_scope == _Scope.pages) ..._pagesBySection(context, allNav, ''),
    ]);
  }

  // ── Results ──────────────────────────────────────────────────────────

  Widget _results(
      BuildContext context, List<SearchEntry> allNav, String query) {
    final c = DbColors.of(context);
    final pages = filterSearch(allNav, query);
    final tooShort = query.length < 2;

    final wantPeople = _scope == _Scope.all || _scope == _Scope.people;
    final wantPages = _scope == _Scope.all || _scope == _Scope.pages;
    final wantMessages = _scope == _Scope.all || _scope == _Scope.messages;
    final preview = _scope == _Scope.all;

    final hasPeople = wantPeople && _people.isNotEmpty;
    final hasPages = wantPages && pages.isNotEmpty;
    final hasMessages = wantMessages && _messages.isNotEmpty;

    final children = <Widget>[];

    // 1. People
    if (hasPeople) {
      final shown = preview ? _people.take(_preview).toList() : _people;
      children.addAll([
        _Header(
          title: context.t('search.people'),
          count: _people.length,
          action: preview && _people.length > _preview
              ? dayTr(context, 'search.seeAll', 'See all')
              : null,
          onAction: () => _setScope(_Scope.people),
        ),
        DayMenuGroup(rows: [
          for (final p in shown)
            _PersonRow(person: p, query: query, onTap: () => _goPerson(p)),
        ]),
      ]);
    }

    // 2. Pages & features
    if (hasPages) {
      if (preview) {
        final shown = pages.take(_preview).toList();
        children.addAll([
          _Header(
            title: dayTr(context, 'search.pages', 'Pages'),
            count: pages.length,
            action: pages.length > _preview
                ? dayTr(context, 'search.seeAll', 'See all')
                : null,
            onAction: () => _setScope(_Scope.pages),
          ),
          DayMenuGroup(rows: [
            for (final e in shown)
              _NavRow(
                entry: e,
                query: query,
                icon: _iconFor(e.route),
                onTap: () => _goNav(e),
              ),
          ]),
        ]);
      } else {
        children.addAll(_pagesBySection(context, pages, query));
      }
    }

    // 3. Messages
    if (hasMessages) {
      final shown = preview ? _messages.take(_preview).toList() : _messages;
      children.addAll([
        _Header(
          title: context.t('search.messages'),
          count: _messages.length,
          action: preview && _messages.length > _preview
              ? dayTr(context, 'search.seeAll', 'See all')
              : null,
          onAction: () => _setScope(_Scope.messages),
        ),
        DayMenuGroup(rows: [
          for (final hit in shown)
            _MessageRow(hit: hit, query: query, onTap: () => _goMessage(hit)),
        ]),
      ]);
    }

    // Hint while people / messages can't be searched yet.
    if (tooShort && (wantPeople || wantMessages)) {
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(6, 14, 6, 0),
        child: Text(
          dayTr(context, 'search.minChars',
              'Type at least 2 letters to start searching.'),
          style: DbType.caption.copyWith(color: c.textMuted),
        ),
      ));
    }

    if (!hasPeople && !hasPages && !hasMessages && !_loading && !tooShort) {
      return _list(const ValueKey('empty'), [
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: DayEmpty(
            icon: LucideIcons.searchX,
            tint: DayTone.gray,
            title: context.t('search.noResults', {'q': query}),
            subtitle: dayTr(context, 'search.noResultsHint',
                'Check the spelling, or try a username or another word.'),
          ),
        ),
      ]);
    }

    // While people / messages load, show their shapes in their real
    // positions (people first, messages last) instead of a spinner.
    if (_loading && !tooShort) {
      if (wantPeople && _people.isEmpty) {
        children.insert(0, const SearchSectionSkeleton(rows: 3));
      }
      if (wantMessages && _messages.isEmpty) {
        children.add(const SearchSectionSkeleton(rows: 2, lines: 2));
      }
    }

    return _list(ValueKey('results-$_scope'), children);
  }

  /// Pages grouped by their section ("Learning", "Account"…).
  List<Widget> _pagesBySection(
      BuildContext context, List<SearchEntry> entries, String query) {
    final groups = <String, List<SearchEntry>>{};
    for (final e in entries) {
      groups.putIfAbsent(e.section, () => []).add(e);
    }
    return [
      for (final g in groups.entries) ...[
        _Header(title: g.key, count: g.value.length),
        DayMenuGroup(rows: [
          for (final e in g.value)
            _NavRow(
              entry: e,
              query: query,
              icon: _iconFor(e.route),
              onTap: () => _goNav(e),
            ),
        ]),
      ],
    ];
  }

  /// Icon for a destination, picked from its route.
  static IconData _iconFor(String route) {
    const map = <String, IconData>{
      '/chat': LucideIcons.messageCircle,
      '/school': LucideIcons.graduationCap,
      '/review': LucideIcons.rotateCcw,
      '/learn': LucideIcons.bookOpen,
      '/vocabulary': LucideIcons.languages,
      '/stories': LucideIcons.bookMarked,
      '/practice': LucideIcons.target,
      '/speaking': LucideIcons.mic,
      '/radio': LucideIcons.radio,
      '/match': LucideIcons.shuffle,
      '/social': LucideIcons.users,
      '/gamification/leaderboard': LucideIcons.trophy,
      '/league': LucideIcons.trophy,
      '/gamification/shop': LucideIcons.gem,
      '/gem-store': LucideIcons.gem,
      '/gamification': LucideIcons.listChecks,
      '/quests': LucideIcons.listChecks,
      '/adventure': LucideIcons.compass,
      '/notifications': LucideIcons.bell,
      '/settings': LucideIcons.settings,
      '/profile': LucideIcons.userCircle,
      '/body': LucideIcons.heartPulse,
      '/ledger': LucideIcons.wallet,
      '/work': LucideIcons.briefcase,
      '/widgets': LucideIcons.layoutDashboard,
      '/legal': LucideIcons.fileText,
    };
    String? best;
    for (final k in map.keys) {
      if ((route == k || route.startsWith('$k/') || route.startsWith(k)) &&
          (best == null || k.length > best.length)) {
        best = k;
      }
    }
    return best == null ? LucideIcons.arrowUpRight : map[best]!;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Pieces
// ═══════════════════════════════════════════════════════════════════════════

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: true,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: DbType.body.copyWith(color: c.text, fontSize: 15.5),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          hintStyle: DbType.body.copyWith(color: c.textFaint, fontSize: 15),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          prefixIcon: Icon(LucideIcons.search, color: c.textMuted, size: 19),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 42, minHeight: 20),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  icon: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: c.textFaint,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(LucideIcons.x, color: c.surface, size: 13),
                  ),
                  splashRadius: 16,
                  onPressed: onClear,
                ),
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final fg = selected ? Colors.white : c.text;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: DayPressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.primary : c.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? c.primary : c.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon,
                    size: 14, color: selected ? Colors.white : c.textMuted),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: DbType.body.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    this.count = 0,
    this.action,
    this.onAction,
  });
  final String title;
  final int count;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 14, 0, 6),
      child: SizedBox(
        height: 30,
        child: Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.body.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Text(
                '$count',
                style: DbType.caption.copyWith(
                  color: c.textFaint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const Spacer(),
            if (action != null && onAction != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  action!,
                  style: DbType.body.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Text with the first case-insensitive match of [query] in bold brand color.
class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.text,
    required this.query,
    required this.style,
    this.maxLines = 1,
  });
  final String text;
  final String query;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final q = query.trim();
    final i = q.isEmpty ? -1 : text.toLowerCase().indexOf(q.toLowerCase());
    if (i < 0) {
      return Text(text,
          maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style);
    }
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, i)),
          TextSpan(
            text: text.substring(i, i + q.length),
            style: TextStyle(color: c.primary, fontWeight: FontWeight.w800),
          ),
          TextSpan(text: text.substring(i + q.length)),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.size = 40});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = DayTone.avatarFor(name);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(tone, Colors.white, 0.22)!, tone],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RecentPerson extends StatelessWidget {
  const _RecentPerson({
    required this.username,
    required this.onTap,
    required this.onRemove,
  });
  final String username;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: SizedBox(
        width: 66,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                DayPressable(
                  onTap: onTap,
                  child: _Avatar(name: username, size: 56),
                ),
                PositionedDirectional(
                  top: -2,
                  end: -2,
                  child: Semantics(
                    button: true,
                    label: context.t('search.removeRecent'),
                    child: GestureDetector(
                      onTap: onRemove,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: c.textFaint,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.bg, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.x, size: 10, color: c.bg),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: DbType.caption.copyWith(
                color: c.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DayPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: c.primary),
            const SizedBox(width: 7),
            Text(
              label,
              style: DbType.body.copyWith(
                color: c.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: child,
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.entry,
    required this.query,
    required this.icon,
    required this.onTap,
  });
  final SearchEntry entry;
  final String query;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return _RowShell(
      onTap: onTap,
      child: Row(
        children: [
          DayIconTile(icon: icon, tint: c.primary, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Highlight(
                  text: entry.label,
                  query: query,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  entry.section,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          Icon(dayChevron(context), size: 18, color: c.textFaint),
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.person,
    required this.query,
    required this.onTap,
  });
  final SearchResult person;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return _RowShell(
      onTap: onTap,
      child: Row(
        children: [
          _Avatar(name: person.username),
          const SizedBox(width: 12),
          Expanded(
            child: _Highlight(
              text: '@${person.username}',
              query: query,
              style: DbType.body.copyWith(
                color: c.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (person.isFriend) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: DayTone.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                context.t('auto.friends'),
                style: DbType.caption.copyWith(
                  color: DayTone.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(width: 6),
          Icon(dayChevron(context), size: 18, color: c.textFaint),
        ],
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.hit,
    required this.query,
    required this.onTap,
  });
  final MessageSearchHit hit;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final name = hit.conversationTitle ?? context.t('chat.title');
    return _RowShell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChatAvatar(
            name: name,
            isGroup: hit.conversationType == 'group',
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                _Highlight(
                  text: hit.body.isEmpty
                      ? context.t('auto.attachment')
                      : '${hit.senderUsername}: ${hit.body}',
                  query: query,
                  maxLines: 2,
                  style: DbType.caption.copyWith(
                    color: c.textMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
