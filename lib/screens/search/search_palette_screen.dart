import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../theme/app_theme.dart';
import '../../providers/chat_provider.dart';
import '../../providers/social_provider.dart';
import '../../models/chat.dart';
import '../../models/social.dart';
import '../../widgets/chat/chat_avatar.dart';
import 'search_index.dart';
import '../../core/auth/auth_provider.dart';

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

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final allNav = kSearchIndex(context);
    final query = _ctl.text.trim();
    final navResults = query.isEmpty ? allNav : filterSearch(allNav, query);

    final showRecent = query.isEmpty && _recent.isNotEmpty;
    final showPeople = query.isNotEmpty && _people.isNotEmpty;
    final showMessages = query.isNotEmpty && _messages.isNotEmpty;
    final showNav = navResults.isNotEmpty;
    final hasAnything = showRecent || showPeople || showMessages || showNav;

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 12,
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: p.paper,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line),
          ),
          child: TextField(
            controller: _ctl,
            focusNode: _focus,
            autofocus: true,
            onChanged: _onChanged,
            textAlignVertical: TextAlignVertical.center,
            decoration: InputDecoration(
              isDense: true,
              hintText: context.t('auto.search'),
              hintStyle: TextStyle(color: p.slate, fontSize: 15),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              prefixIcon: Icon(LucideIcons.search, color: p.slate, size: 19),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 40, minHeight: 20),
              suffixIcon: _ctl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(LucideIcons.x, color: p.slate, size: 17),
                      splashRadius: 16,
                      onPressed: () {
                        _debounce?.cancel();
                        _seq++;
                        setState(() {
                          _ctl.clear();
                          _people = [];
                          _messages = [];
                          _loading = false;
                        });
                      },
                    ),
            ),
            style: TextStyle(fontSize: 15.5, color: p.ink),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.t('common.close'),
                  style: TextStyle(
                      color: p.primary, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading)
            LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: p.surface,
              valueColor: AlwaysStoppedAnimation(p.primary),
            ),
          Expanded(
            child: !hasAnything
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: p.surface,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.searchX,
                              size: 28, color: p.slate),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          query.isEmpty
                              ? context.t('auto.search')
                              : context.t(
                                  'search.noResults', {'q': _ctl.text}),
                          style: TextStyle(
                              color: p.slate,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      if (showRecent) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.t('search.recent'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w700,
                                    color: p.slate,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _clearRecent,
                                child: Icon(LucideIcons.x,
                                    size: 14, color: p.slate),
                              ),
                            ],
                          ),
                        ),
                        for (final r in _recent)
                          _PersonRow(
                            person: _recentToSearchResult(r),
                            palette: p,
                            onTap: () => _goPerson(_recentToSearchResult(r)),
                            onRemove: () => _removeRecent(
                                (_recentToSearchResult(r)).id),
                          ),
                      ],
                      if (showPeople) ...[
                        _sectionHeader(context, context.t('search.people')),
                        for (final person in _people)
                          _PersonRow(
                            person: person,
                            palette: p,
                            onTap: () => _goPerson(person),
                          ),
                      ],
                      if (showMessages) ...[
                        _sectionHeader(context, context.t('search.messages')),
                        for (final hit in _messages)
                          _MessageRow(
                            hit: hit,
                            palette: p,
                            onTap: () => _goMessage(hit),
                          ),
                      ],
                      if (showNav) ...[
                        if (showPeople || showMessages)
                          _sectionHeader(context, context.t('search.navigation')),
                        for (final e in navResults)
                          _NavRow(
                            entry: e,
                            palette: p,
                            onTap: () => _goNav(e),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String label) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
          color: p.slate,
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow(
      {required this.entry, required this.palette, required this.onTap});
  final SearchEntry entry;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Icon(LucideIcons.arrowRight, size: 16, color: palette.slate),
              const SizedBox(width: 12),
              Expanded(
                child: Text(entry.label,
                    style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: palette.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.person,
    required this.palette,
    required this.onTap,
    this.onRemove,
  });
  final SearchResult person;
  final AppPalette palette;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final initial =
        person.username.isNotEmpty ? person.username[0].toUpperCase() : '?';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(initial,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: palette.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('@${person.username}',
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: palette.ink)),
                    if (person.isFriend)
                      Text(context.t('auto.friends'),
                          style: TextStyle(
                              fontSize: 11.5, color: palette.slate)),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: Icon(LucideIcons.x, size: 16, color: palette.slate),
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: context.t('search.removeRecent'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow(
      {required this.hit, required this.palette, required this.onTap});
  final MessageSearchHit hit;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = hit.conversationTitle ?? context.t('chat.title');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              ChatAvatar(
                name: name,
                isGroup: hit.conversationType == 'group',
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hit.body.isEmpty
                          ? context.t('auto.attachment')
                          : hit.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: palette.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$name · ${hit.senderUsername}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: palette.slate),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
