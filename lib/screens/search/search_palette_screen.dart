import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../theme/app_theme.dart';
import 'search_index.dart';

class SearchPaletteScreen extends StatefulWidget {
  const SearchPaletteScreen({super.key});
  @override
  State<SearchPaletteScreen> createState() => _SearchPaletteScreenState();
}

class _SearchPaletteScreenState extends State<SearchPaletteScreen> {
  final _ctl = TextEditingController();
  final _focus = FocusNode();
  List<SearchEntry> _results = kSearchIndex;
  int _highlighted = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _ctl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _update(String q) {
    setState(() {
      _results = filterSearch(q);
      _highlighted = 0;
    });
  }

  void _go(SearchEntry e) {
    Navigator.pop(context);
    Navigator.pushNamed(context, e.route);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    // Group by section, preserving order
    final grouped = <String, List<SearchEntry>>{};
    for (final e in _results) {
      grouped.putIfAbsent(e.section, () => []).add(e);
    }

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,
        titleSpacing: 0,
        title: TextField(
          controller: _ctl,
          focusNode: _focus,
          autofocus: true,
          onChanged: _update,
          decoration: InputDecoration(
            hintText: 'Search…',
            border: InputBorder.none,
            prefixIcon: Icon(LucideIcons.search, color: p.slate),
            suffixIcon: _ctl.text.isEmpty
                ? null
                : IconButton(
                    icon: Icon(LucideIcons.x, color: p.slate),
                    onPressed: () {
                      _ctl.clear();
                      _update('');
                    },
                  ),
          ),
          style: TextStyle(fontSize: 16, color: p.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: p.primary)),
          ),
        ],
      ),
      body: _results.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.searchX, size: 48, color: p.slate),
                  const SizedBox(height: 12),
                  Text('No results for "${_ctl.text}"',
                      style: TextStyle(color: p.slate)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final entry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Text(
                      entry.key.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                        color: p.slate,
                      ),
                    ),
                  ),
                  ...entry.value.map((e) {
                    final idx = _results.indexOf(e);
                    final active = idx == _highlighted;
                    return Material(
                      color: active
                          ? p.primary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () => _go(e),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(e.label,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight:
                                          active ? FontWeight.w800 : FontWeight.w600,
                                      color: p.ink,
                                    )),
                              ),
                              Text(e.route,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: p.slate)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.line)),
        ),
        child: Row(
          children: [
            Text('${_results.length} results',
                style: TextStyle(fontSize: 11.5, color: p.slate)),
          ],
        ),
      ),
    );
  }
}
